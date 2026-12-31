<?php

namespace App\Services;

use App\Helpers\NotificationHelper;
use App\Mail\PaymentConfirmationMail;
use App\Models\Agent;
use App\Models\Wallet;
use App\Models\WalletTransaction;
use Illuminate\Database\QueryException;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;

/**
 * Shared, idempotent Paystack deposit settlement service used by both API verification
 * and asynchronous Paystack charge.success webhooks.
 */
class WalletDepositService
{
    /**
     * Validate Paystack charge payload and atomically credit the owning agent's wallet.
     *
     * @return array{
     *   status: 'credited'|'already_processed'|'rejected',
     *   http_code: int,
     *   message: string,
     *   data?: array<string, mixed>
     * }
     */
    public function settlePaystackDeposit(
        array $chargeData,
        ?int $authenticatedAgentId = null,
        string $sourceApp = 'agent_app'
    ): array {
        $reference = isset($chargeData['reference']) ? trim((string) $chargeData['reference']) : '';
        if ($reference === '') {
            return [
                'status' => 'rejected',
                'http_code' => 400,
                'message' => 'Missing payment reference',
            ];
        }

        if (($chargeData['status'] ?? null) !== 'success') {
            return [
                'status' => 'rejected',
                'http_code' => 400,
                'message' => 'Payment was not successful',
            ];
        }

        $currency = strtoupper((string) ($chargeData['currency'] ?? 'NGN'));
        if ($currency !== 'NGN') {
            return [
                'status' => 'rejected',
                'http_code' => 400,
                'message' => 'Unsupported currency',
            ];
        }

        $metadata = is_array($chargeData['metadata'] ?? null) ? $chargeData['metadata'] : [];
        if (($metadata['type'] ?? null) !== 'wallet_deposit') {
            return [
                'status' => 'rejected',
                'http_code' => 400,
                'message' => 'Invalid transaction type',
            ];
        }

        $metadataAgentId = isset($metadata['agent_id']) && is_numeric($metadata['agent_id'])
            ? (int) $metadata['agent_id']
            : 0;
        if ($metadataAgentId <= 0) {
            return [
                'status' => 'rejected',
                'http_code' => 400,
                'message' => 'Missing agent ownership metadata',
            ];
        }

        // Prevent one authenticated agent from claiming another agent's Paystack deposit reference.
        if ($authenticatedAgentId !== null && $metadataAgentId !== $authenticatedAgentId) {
            Log::warning('Cross-account deposit claim blocked', [
                'authenticated_agent_id' => $authenticatedAgentId,
                'metadata_agent_id' => $metadataAgentId,
                'reference' => $reference,
            ]);
            return [
                'status' => 'rejected',
                'http_code' => 403,
                'message' => 'This payment reference does not belong to your account',
            ];
        }

        $paidKobo = is_numeric($chargeData['amount'] ?? null) ? (int) $chargeData['amount'] : 0;
        if ($paidKobo <= 0) {
            return [
                'status' => 'rejected',
                'http_code' => 400,
                'message' => 'Invalid paid amount from gateway',
            ];
        }

        if (isset($metadata['wallet_amount']) && is_numeric($metadata['wallet_amount'])) {
            $metaKobo = Wallet::toKobo($metadata['wallet_amount']);
            if (abs($metaKobo - $paidKobo) > 1) {
                Log::warning('Deposit metadata amount mismatch with Paystack charge amount', [
                    'reference' => $reference,
                    'paid_kobo' => $paidKobo,
                    'metadata_kobo' => $metaKobo,
                ]);
                return [
                    'status' => 'rejected',
                    'http_code' => 400,
                    'message' => 'Payment amount mismatch',
                ];
            }
        }

        $agent = Agent::where('agent_id', $metadataAgentId)->first();
        if (!$agent) {
            return [
                'status' => 'rejected',
                'http_code' => 404,
                'message' => 'Agent account not found',
            ];
        }

        $grossAmount = round($paidKobo / 100, 2);
        $platformFee = Wallet::currentPlatformFee(0.0);
        $feeKobo = Wallet::toKobo($platformFee);
        $netKobo = $paidKobo - $feeKobo;

        if ($netKobo <= 0) {
            return [
                'status' => 'rejected',
                'http_code' => 400,
                'message' => 'Paid amount does not cover the platform fee',
            ];
        }

        $netAmount = round($netKobo / 100, 2);
        $resultData = null;

        try {
            $outcome = DB::transaction(function () use (
                $agent,
                $reference,
                $grossAmount,
                $platformFee,
                $netAmount,
                $sourceApp,
                &$resultData
            ) {
                $existing = WalletTransaction::where('paystack_reference', $reference)
                    ->where('transaction_type', WalletTransaction::TYPE_DEPOSIT)
                    ->lockForUpdate()
                    ->first();

                if ($existing) {
                    $wallet = Wallet::getOrCreate((int) $agent->agent_id, 'agent');
                    $resultData = [
                        'new_balance' => (float) $wallet->available_balance,
                        'gross_amount' => $grossAmount,
                        'platform_fee' => (float) $existing->fee,
                        'net_amount' => (float) $existing->net_amount,
                    ];
                    return 'already_processed';
                }

                $wallet = Wallet::lockForOwner((int) $agent->agent_id, 'agent');
                $balanceBefore = (float) $wallet->available_balance;

                if (!$wallet->credit($netAmount)) {
                    throw new \RuntimeException('Failed to credit agent wallet');
                }

                $balanceAfter = (float) $wallet->available_balance;

                WalletTransaction::createDeposit(
                    $wallet,
                    $grossAmount,
                    $platformFee,
                    'Wallet Deposit via Paystack',
                    $reference,
                    null,
                    null,
                    $balanceBefore,
                    $balanceAfter
                );

                if ($platformFee > 0) {
                    DB::table('platform_fee_logs')->insert([
                        'transaction_reference' => $reference,
                        'source_app' => $sourceApp,
                        'user_id' => $agent->agent_id,
                        'amount' => $platformFee,
                        'description' => 'Platform fee for Wallet Deposit',
                        'created_at' => now(),
                    ]);
                }

                $resultData = [
                    'new_balance' => $balanceAfter,
                    'gross_amount' => $grossAmount,
                    'platform_fee' => $platformFee,
                    'net_amount' => $netAmount,
                ];

                return 'credited';
            });
        } catch (QueryException $e) {
            // Unique key collision on paystack_reference means a concurrent request settled first.
            $sqlState = $e->errorInfo[0] ?? '';
            $driverCode = (int) ($e->errorInfo[1] ?? 0);
            if ($sqlState === '23000' || $driverCode === 1062 || $driverCode === 19) {
                $wallet = Wallet::getOrCreate((int) $agent->agent_id, 'agent');
                return [
                    'status' => 'already_processed',
                    'http_code' => 200,
                    'message' => 'Transaction already processed',
                    'data' => [
                        'new_balance' => (float) $wallet->available_balance,
                        'gross_amount' => $grossAmount,
                        'platform_fee' => $platformFee,
                        'net_amount' => $netAmount,
                    ],
                ];
            }
            throw $e;
        }

        if ($outcome === 'already_processed') {
            return [
                'status' => 'already_processed',
                'http_code' => 200,
                'message' => 'Transaction already processed',
                'data' => $resultData ?? [],
            ];
        }

        // Send notifications & confirmation email outside the DB transaction.
        try {
            $title = 'Wallet Deposit Successful';
            $body = 'Your wallet has been credited with ₦' . number_format($netAmount, 2)
                . ' (Gross: ₦' . number_format($grossAmount, 2)
                . ', Fee: ₦' . number_format($platformFee, 2) . ')';

            NotificationHelper::sendAgentNotification(
                (int) $agent->agent_id,
                'wallet_deposit',
                $title,
                $body,
                [
                    'gross_amount' => $grossAmount,
                    'platform_fee' => $platformFee,
                    'net_amount' => $netAmount,
                    'reference' => $reference,
                ]
            );

            $paymentData = [
                'userName' => $agent->first_name ?: 'Agent',
                'amount' => $netAmount,
                'transactionId' => $reference,
                'reference' => $reference,
                'paymentMethod' => 'Card (Paystack)',
                'paymentDate' => now()->format('Y-m-d H:i:s'),
                'description' => 'Wallet Deposit (Platform Fee: ₦' . number_format($platformFee, 2) . ' deducted)',
            ];

            Mail::to($agent->email)->send(new PaymentConfirmationMail($paymentData));
        } catch (\Exception $e) {
            Log::error('Deposit Notification Error: ' . $e->getMessage());
        }

        return [
            'status' => 'credited',
            'http_code' => 200,
            'message' => 'Wallet funded successfully',
            'data' => $resultData ?? [],
        ];
    }
}
