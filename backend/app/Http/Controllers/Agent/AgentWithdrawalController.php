<?php

namespace App\Http\Controllers\Agent;

use App\Http\Controllers\Controller;
use App\Models\Wallet;
use App\Models\WalletTransaction;
use App\Models\TransferRecipient;
use App\Models\WithdrawalRequest;
use Illuminate\Http\Request;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Validator;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\Cache;
use App\Helpers\NotificationHelper;
use App\Mail\WithdrawalInitiatedMail;
use App\Mail\BankAccountAddedMail;

class AgentWithdrawalController extends Controller
{
    private string $paystackSecretKey;
    private string $paystackBaseUrl = 'https://api.paystack.co';

    // Constants for withdrawal limits
    private const MIN_NET_WITHDRAWAL = 1000;
    private const MAX_WITHDRAWAL = 10000000;
    private const PAYSTACK_TIMEOUT_SECONDS = 15;
    private const WITHDRAWAL_LOCK_SECONDS = 30;

    public function __construct()
    {
        $this->paystackSecretKey = (string) config('services.paystack.secret_key', '');
    }

    /**
     * Get list of Nigerian banks from Paystack
     */
    public function getBanks(Request $request): JsonResponse
    {
        try {
            $response = Http::timeout(self::PAYSTACK_TIMEOUT_SECONDS)
                ->withHeaders([
                    'Authorization' => 'Bearer ' . $this->paystackSecretKey,
                ])->get($this->paystackBaseUrl . '/bank', [
                    'country' => 'nigeria',
                    'perPage' => 100,
                ]);

            if ($response->successful()) {
                $banks = $response->json()['data'] ?? [];

                // Format banks for frontend
                $formattedBanks = collect($banks)->map(function ($bank) {
                    return [
                        'code' => $bank['code'],
                        'name' => $bank['name'],
                        'slug' => $bank['slug'] ?? null,
                    ];
                })->sortBy('name')->values();

                return response()->json([
                    'success' => true,
                    'data' => ['banks' => $formattedBanks]
                ], 200);
            }

            Log::error('Failed to fetch banks. Paystack Response: ' . $response->body());
            return response()->json([
                'success' => false,
                'message' => 'An error occurred while loading the list of banks. Please try again later.'
            ], 500);

        } catch (\Exception $e) {
            Log::error('Failed to fetch banks: ' . $e->getMessage());
            return response()->json([
                'success' => false,
                'message' => 'An error occurred while fetching the list of banks. Please try again later.'
            ], 500);
        }
    }

    /**
     * Verify bank account using Paystack
     */
    public function verifyBankAccount(Request $request): JsonResponse
    {
        try {
            $validator = Validator::make($request->all(), [
                'account_number' => 'required|digits:10',
                'bank_code' => 'required|string|max:20',
            ]);

            if ($validator->fails()) {
                return response()->json([
                    'success' => false,
                    'message' => 'Validation failed',
                    'errors' => $validator->errors()
                ], 422);
            }

            $response = Http::timeout(self::PAYSTACK_TIMEOUT_SECONDS)
                ->withHeaders([
                    'Authorization' => 'Bearer ' . $this->paystackSecretKey,
                ])->get($this->paystackBaseUrl . '/bank/resolve', [
                    'account_number' => $request->account_number,
                    'bank_code' => $request->bank_code,
                ]);

            if ($response->successful()) {
                $data = $response->json()['data'] ?? [];

                return response()->json([
                    'success' => true,
                    'message' => 'Account verified successfully',
                    'data' => [
                        'account_number' => $data['account_number'] ?? $request->account_number,
                        'account_name' => $data['account_name'] ?? '',
                        'bank_id' => $data['bank_id'] ?? null,
                    ]
                ], 200);
            }

            $errorMessage = $response->json()['message'] ?? 'Account verification failed';
            return response()->json([
                'success' => false,
                'message' => $errorMessage
            ], 400);

        } catch (\Exception $e) {
            Log::error('Bank verification failed: ' . $e->getMessage());
            return response()->json([
                'success' => false,
                'message' => 'An error occurred during account verification. Please verify the account details and try again.'
            ], 500);
        }
    }

    /**
     * Save bank account as Paystack transfer recipient
     */
    public function saveBankAccount(Request $request): JsonResponse
    {
        try {
            $agent = Auth::guard('agent')->user();

            if (!$agent) {
                return response()->json([
                    'success' => false,
                    'message' => 'Unauthorized'
                ], 401);
            }

            $validator = Validator::make($request->all(), [
                'account_number' => 'required|digits:10',
                'bank_code' => 'required|string|max:20',
                'bank_name' => 'required|string|max:100',
                'account_name' => 'nullable|string|max:255',
            ]);

            if ($validator->fails()) {
                return response()->json([
                    'success' => false,
                    'message' => 'Validation failed',
                    'errors' => $validator->errors()
                ], 422);
            }

            // Check if this account already exists for this agent
            $existing = TransferRecipient::where('user_id', $agent->agent_id)
                ->where('user_type', 'agent')
                ->where('bank_code', $request->bank_code)
                ->where('account_number', $request->account_number)
                ->where('is_active', true)
                ->first();

            if ($existing) {
                return response()->json([
                    'success' => false,
                    'message' => 'This bank account is already saved'
                ], 409);
            }

            // Authoritatively resolve account holder name via Paystack rather than trusting client input.
            $resolveResponse = Http::timeout(self::PAYSTACK_TIMEOUT_SECONDS)
                ->withHeaders([
                    'Authorization' => 'Bearer ' . $this->paystackSecretKey,
                ])->get($this->paystackBaseUrl . '/bank/resolve', [
                    'account_number' => $request->account_number,
                    'bank_code' => $request->bank_code,
                ]);

            $resolvedName = trim((string) ($resolveResponse->json('data.account_name') ?? ''));
            if (!$resolveResponse->successful() || $resolvedName === '') {
                $resolveError = $resolveResponse->json('message') ?? 'Unable to verify bank account details';
                return response()->json([
                    'success' => false,
                    'message' => $resolveError
                ], 400);
            }

            // Create recipient on Paystack using the Paystack-verified account name
            $response = Http::timeout(self::PAYSTACK_TIMEOUT_SECONDS)
                ->withHeaders([
                    'Authorization' => 'Bearer ' . $this->paystackSecretKey,
                    'Content-Type' => 'application/json',
                ])->post($this->paystackBaseUrl . '/transferrecipient', [
                    'type' => 'nuban',
                    'name' => $resolvedName,
                    'account_number' => $request->account_number,
                    'bank_code' => $request->bank_code,
                    'currency' => 'NGN',
                ]);

            if (!$response->successful()) {
                $errorMessage = $response->json()['message'] ?? 'Failed to create recipient';
                Log::error('Paystack recipient creation failed: ' . $errorMessage);
                return response()->json([
                    'success' => false,
                    'message' => $errorMessage
                ], 400);
            }

            $recipientData = $response->json()['data'] ?? [];
            $recipientCode = $recipientData['recipient_code'] ?? null;

            if (!$recipientCode) {
                return response()->json([
                    'success' => false,
                    'message' => 'Failed to get recipient code from Paystack'
                ], 500);
            }

            // Check if this is the first bank account (make it default)
            $isDefault = !TransferRecipient::where('user_id', $agent->agent_id)
                ->where('user_type', 'agent')
                ->where('is_active', true)
                ->exists();

            // Save to database
            $recipient = TransferRecipient::create([
                'user_id' => $agent->agent_id,
                'user_type' => 'agent',
                'recipient_code' => $recipientCode,
                'bank_code' => $request->bank_code,
                'bank_name' => $request->bank_name,
                'account_number' => $request->account_number,
                'account_name' => $resolvedName,
                'is_default' => $isDefault,
                'is_active' => true,
            ]);

            // Send notification and email
            try {
                $accountData = [
                    'userName' => $agent->first_name ?: 'Agent',
                    'bankName' => $recipient->bank_name,
                    'accountNumber' => $recipient->account_number,
                    'accountName' => $recipient->account_name,
                ];

                NotificationHelper::sendAgentNotification(
                    $agent->agent_id,
                    'bank_account_added',
                    'Bank Account Linked',
                    "A new bank account ({$recipient->bank_name}) has been successfully linked to your wallet."
                );

                Mail::to($agent->email)->send(new BankAccountAddedMail($accountData));
            } catch (\Exception $e) {
                Log::error('Bank account notification failed: ' . $e->getMessage());
            }

            return response()->json([
                'success' => true,
                'message' => 'Bank account saved successfully',
                'data' => [
                    'bank_account' => [
                        'id' => $recipient->id,
                        'bank_name' => $recipient->bank_name,
                        'account_number' => $recipient->masked_account_number,
                        'account_name' => $recipient->account_name,
                        'is_default' => $recipient->is_default,
                    ]
                ]
            ], 201);

        } catch (\Exception $e) {
            Log::error('Save bank account failed: ' . $e->getMessage());
            return response()->json([
                'success' => false,
                'message' => 'An error occurred while saving your bank account. Please try again later.'
            ], 500);
        }
    }

    /**
     * Get saved bank accounts for agent
     */
    public function getBankAccounts(Request $request): JsonResponse
    {
        try {
            $agent = Auth::guard('agent')->user();

            if (!$agent) {
                return response()->json([
                    'success' => false,
                    'message' => 'Unauthorized'
                ], 401);
            }

            $recipients = TransferRecipient::getForUser($agent->agent_id, 'agent');

            $formattedAccounts = $recipients->map(function ($r) {
                return [
                    'id' => $r->id,
                    'bank_name' => $r->bank_name,
                    'bank_code' => $r->bank_code,
                    'account_number' => $r->masked_account_number,
                    'account_name' => $r->account_name,
                    'is_default' => $r->is_default,
                    'created_at' => $r->created_at->toIso8601String(),
                ];
            });

            return response()->json([
                'success' => true,
                'data' => ['bank_accounts' => $formattedAccounts]
            ], 200);

        } catch (\Exception $e) {
            Log::error('Failed to fetch bank accounts: ' . $e->getMessage());
            return response()->json([
                'success' => false,
                'message' => 'An error occurred while fetching your bank accounts. Please try again later.'
            ], 500);
        }
    }

    /**
     * Delete a saved bank account
     */
    public function deleteBankAccount(Request $request, int $id): JsonResponse
    {
        try {
            $agent = Auth::guard('agent')->user();

            if (!$agent) {
                return response()->json([
                    'success' => false,
                    'message' => 'Unauthorized'
                ], 401);
            }

            $recipient = TransferRecipient::where('id', $id)
                ->where('user_id', $agent->agent_id)
                ->where('user_type', 'agent')
                ->where('is_active', true)
                ->first();

            if (!$recipient) {
                return response()->json([
                    'success' => false,
                    'message' => 'Bank account not found'
                ], 404);
            }

            // Soft delete by deactivating
            $recipient->deactivate();

            // If this was the default, make another one default
            if ($recipient->is_default) {
                $newDefault = TransferRecipient::where('user_id', $agent->agent_id)
                    ->where('user_type', 'agent')
                    ->where('is_active', true)
                    ->first();

                if ($newDefault) {
                    $newDefault->setAsDefault();
                }
            }

            return response()->json([
                'success' => true,
                'message' => 'Bank account removed successfully'
            ], 200);

        } catch (\Exception $e) {
            Log::error('Failed to remove bank account: ' . $e->getMessage());
            return response()->json([
                'success' => false,
                'message' => 'An error occurred while removing the bank account. Please try again later.'
            ], 500);
        }
    }

    /**
     * Initiate a two-phase safe withdrawal (atomic locked DB debit before Paystack transfer).
     */
    public function withdraw(Request $request): JsonResponse
    {
        $agent = Auth::guard('agent')->user();
        $withdrawalRequest = null;
        $recipient = null;
        $amount = 0.0;
        $platformFee = 0.0;
        $netAmount = 0.0;
        $newBalance = 0.0;

        if (!$agent) {
            return response()->json([
                'success' => false,
                'message' => 'Unauthorized'
            ], 401);
        }

        // Check verification status consistently with (int) cast + verifications table fallback
        $isNinVerified = (int) ($agent->nin_verification ?? 0) === 1 ||
            DB::table('verifications')
                ->where('receiver_id', (string) $agent->id)
                ->where('receiver_type', 'agent')
                ->whereIn('type', ['nin', 'vnin'])
                ->where('status', 'verified')
                ->exists();

        $isBvnVerified = (int) ($agent->bvn_verification ?? 0) === 1 ||
            DB::table('verifications')
                ->where('receiver_id', (string) $agent->id)
                ->where('receiver_type', 'agent')
                ->where('type', 'bvn')
                ->where('status', 'verified')
                ->exists();

        if (!$isNinVerified || !$isBvnVerified) {
            return response()->json([
                'success' => false,
                'message' => 'Please verify your NIN and BVN to complete withdrawal'
            ], 403);
        }

        // Lock per agent longer than the outbound Paystack HTTP timeout to prevent overlapping retries.
        $lock = Cache::lock('withdrawal_agent_' . $agent->agent_id, self::WITHDRAWAL_LOCK_SECONDS);

        if (!$lock->get()) {
            return response()->json([
                'success' => false,
                'message' => 'A withdrawal is already processing. Please wait.'
            ], 429);
        }

        try {
            $validator = Validator::make($request->all(), [
                'amount' => [
                    'required',
                    'numeric',
                    'regex:/^\d+(\.\d{1,2})?$/',
                    'min:' . self::MIN_NET_WITHDRAWAL,
                    'max:' . self::MAX_WITHDRAWAL,
                ],
                'recipient_id' => 'required|integer|min:1',
            ]);

            if ($validator->fails()) {
                return response()->json([
                    'success' => false,
                    'message' => $validator->errors()->first(),
                    'errors' => $validator->errors()
                ], 422);
            }

            $amount = round((float) $request->amount, 2);
            $amountKobo = Wallet::toKobo($amount);
            $recipientId = (int) $request->recipient_id;

            // Phase 1: Atomically verify recipient, fee, and balance under row lock BEFORE calling Paystack.
            $phase1Error = DB::transaction(function () use (
                $agent,
                $amount,
                $amountKobo,
                $recipientId,
                &$recipient,
                &$platformFee,
                &$netAmount,
                &$withdrawalRequest,
                &$newBalance
            ) {
                $wallet = Wallet::lockForOwner((int) $agent->agent_id, 'agent');

                $recipient = TransferRecipient::where('id', $recipientId)
                    ->where('user_id', $agent->agent_id)
                    ->where('user_type', 'agent')
                    ->where('is_active', true)
                    ->lockForUpdate()
                    ->first();

                if (!$recipient) {
                    return ['code' => 404, 'message' => 'Bank account not found'];
                }

                $platformFee = Wallet::currentPlatformFee(0.0);
                $feeKobo = Wallet::toKobo($platformFee);
                $netKobo = $amountKobo - $feeKobo;

                if ($netKobo < Wallet::toKobo(self::MIN_NET_WITHDRAWAL)) {
                    return [
                        'code' => 400,
                        'message' => 'Net withdrawal amount must be at least ₦' . number_format(self::MIN_NET_WITHDRAWAL),
                    ];
                }

                if (!$wallet->canWithdraw($amount)) {
                    return ['code' => 400, 'message' => 'Insufficient balance'];
                }

                // Prevent accidental rapid duplicate withdrawal submissions within 5 seconds
                $recentDuplicate = WithdrawalRequest::where('user_id', $agent->agent_id)
                    ->where('user_type', 'agent')
                    ->whereIn('status', [WithdrawalRequest::STATUS_PENDING, WithdrawalRequest::STATUS_PROCESSING])
                    ->where('created_at', '>=', now()->subSeconds(5))
                    ->lockForUpdate()
                    ->exists();

                if ($recentDuplicate) {
                    return [
                        'code' => 429,
                        'message' => 'A withdrawal was just initiated. Please check your transaction history.',
                    ];
                }

                $netAmount = round($netKobo / 100, 2);
                $reference = WithdrawalRequest::generateReference();
                $balanceBefore = (float) $wallet->available_balance;

                if (!$wallet->debit($amount)) {
                    return ['code' => 400, 'message' => 'Insufficient balance'];
                }
                $wallet->recordWithdrawal($amount);
                $newBalance = (float) $wallet->available_balance;

                $walletTransaction = WalletTransaction::createWithdrawal(
                    $wallet,
                    $amount,
                    $platformFee,
                    $recipient->getRecipientCode(),
                    'Withdrawal to ' . $recipient->bank_name . ' - ' . $recipient->masked_account_number,
                    $reference,
                    $balanceBefore,
                    $newBalance
                );

                $withdrawalRequest = WithdrawalRequest::create([
                    'user_id' => $agent->agent_id,
                    'user_type' => 'agent',
                    'wallet_transaction_id' => $walletTransaction->id,
                    'recipient_id' => $recipient->id,
                    'amount' => $amount,
                    'fee' => $platformFee,
                    'net_amount' => $netAmount,
                    'currency' => 'NGN',
                    'reference' => $reference,
                    'paystack_reference' => $reference,
                    'status' => WithdrawalRequest::STATUS_PENDING,
                ]);

                return null;
            });

            if ($phase1Error !== null) {
                return response()->json([
                    'success' => false,
                    'message' => $phase1Error['message'],
                ], $phase1Error['code']);
            }

            // Phase 2: Dispatch Paystack transfer outside the DB lock using the committed idempotent reference.
            $netKobo = Wallet::toKobo($netAmount);
            try {
                $paystackResponse = Http::timeout(self::PAYSTACK_TIMEOUT_SECONDS)
                    ->withHeaders([
                        'Authorization' => 'Bearer ' . $this->paystackSecretKey,
                        'Content-Type' => 'application/json',
                    ])->post($this->paystackBaseUrl . '/transfer', [
                        'source' => 'balance',
                        'amount' => $netKobo,
                        'recipient' => $recipient->getRecipientCode(),
                        'reason' => 'Agent withdrawal - ' . $withdrawalRequest->reference,
                        'reference' => $withdrawalRequest->reference,
                    ]);
            } catch (\Exception $httpEx) {
                // Network timeout/connection uncertainty: DO NOT roll back or refund blindly.
                // Keep status as pending so Paystack webhook reconciles safely.
                Log::warning('Paystack transfer HTTP exception; keeping withdrawal pending', [
                    'reference' => $withdrawalRequest->reference,
                    'error' => $httpEx->getMessage(),
                ]);

                return response()->json([
                    'success' => true,
                    'message' => 'Withdrawal is being processed. Please check your transaction history shortly.',
                    'data' => [
                        'withdrawal' => [
                            'id' => $withdrawalRequest->id,
                            'amount' => (float) $amount,
                            'fee' => (float) $platformFee,
                            'net_amount' => (float) $netAmount,
                            'status' => $withdrawalRequest->status,
                            'reference' => $withdrawalRequest->reference,
                            'bank_name' => $recipient->bank_name,
                            'account_number' => $recipient->masked_account_number,
                        ],
                        'new_balance' => (float) $newBalance,
                    ],
                ], 200);
            }

            $httpStatus = $paystackResponse->status();
            $transferData = $paystackResponse->json('data') ?? [];
            $transferStatus = strtolower((string) ($transferData['status'] ?? ''));

            // Definitive 4xx rejection or inline failed status: refund atomically inside DB lock.
            if (($httpStatus >= 400 && $httpStatus < 500) || $transferStatus === 'failed') {
                $reason = $paystackResponse->json('message') ?? 'Transfer initiation rejected';
                $refundedBalance = $this->refundFailedInitiation($withdrawalRequest->id, $reason);

                return response()->json([
                    'success' => false,
                    'message' => $reason,
                    'data' => $refundedBalance !== null ? ['new_balance' => $refundedBalance] : null,
                ], 400);
            }

            // 5xx or ambiguous Paystack error: keep pending so webhook reconciles safely.
            if (!$paystackResponse->successful()) {
                Log::warning('Paystack transfer returned non-2xx server status; keeping pending', [
                    'reference' => $withdrawalRequest->reference,
                    'status' => $httpStatus,
                    'body' => $paystackResponse->body(),
                ]);

                return response()->json([
                    'success' => true,
                    'message' => 'Withdrawal is being processed. Please check your transaction history shortly.',
                    'data' => [
                        'withdrawal' => [
                            'id' => $withdrawalRequest->id,
                            'amount' => (float) $amount,
                            'fee' => (float) $platformFee,
                            'net_amount' => (float) $netAmount,
                            'status' => $withdrawalRequest->status,
                            'reference' => $withdrawalRequest->reference,
                            'bank_name' => $recipient->bank_name,
                            'account_number' => $recipient->masked_account_number,
                        ],
                        'new_balance' => (float) $newBalance,
                    ],
                ], 200);
            }

            $transferCode = (string) ($transferData['transfer_code'] ?? '');
            if ($transferCode !== '') {
                $withdrawalRequest->markProcessing($transferCode, $withdrawalRequest->reference);
            }

            return response()->json([
                'success' => true,
                'message' => 'Withdrawal initiated successfully',
                'data' => [
                    'withdrawal' => [
                        'id' => $withdrawalRequest->id,
                        'amount' => (float) $amount,
                        'fee' => (float) $platformFee,
                        'net_amount' => (float) $netAmount,
                        'status' => $withdrawalRequest->status,
                        'reference' => $withdrawalRequest->reference,
                        'bank_name' => $recipient->bank_name,
                        'account_number' => $recipient->masked_account_number,
                    ],
                    'new_balance' => (float) $newBalance,
                ]
            ], 200);

        } catch (\Exception $e) {
            Log::error('Withdrawal error: ' . $e->getMessage());
            return response()->json([
                'success' => false,
                'message' => 'An error occurred while processing your withdrawal. Please try again later.'
            ], 500);
        } finally {
            if ($withdrawalRequest instanceof WithdrawalRequest
                && $recipient instanceof TransferRecipient
                && in_array($withdrawalRequest->status, [WithdrawalRequest::STATUS_PROCESSING, WithdrawalRequest::STATUS_PENDING], true)
                && $newBalance >= 0
            ) {
                try {
                    $withdrawalData = [
                        'userName' => $agent->first_name ?: 'Agent',
                        'grossAmount' => (float) $amount,
                        'platformFee' => (float) $platformFee,
                        'netAmount' => (float) $netAmount,
                        'bankName' => $recipient->bank_name,
                        'accountNumber' => $recipient->masked_account_number,
                        'reference' => $withdrawalRequest->reference,
                    ];

                    NotificationHelper::sendAgentNotification(
                        $agent->agent_id,
                        'withdrawal_initiated',
                        'Withdrawal Initiated',
                        "You have initiated a withdrawal of ₦" . number_format($netAmount, 2) . " to your {$recipient->bank_name} account."
                    );

                    Mail::to($agent->email)->send(new WithdrawalInitiatedMail($withdrawalData));
                } catch (\Exception $e) {
                    Log::error('Withdrawal notification failed: ' . $e->getMessage());
                }
            }

            $lock?->release();
        }
    }

    /**
     * Atomically refund a definitively rejected withdrawal initiation inside a row lock.
     */
    private function refundFailedInitiation(int $withdrawalRequestId, string $reason): ?float
    {
        return DB::transaction(function () use ($withdrawalRequestId, $reason) {
            $lockedRequest = WithdrawalRequest::where('id', $withdrawalRequestId)
                ->lockForUpdate()
                ->first();

            if (!$lockedRequest || !$lockedRequest->isPending()) {
                return null;
            }

            $lockedRequest->markFailed($reason);

            $walletTransaction = WalletTransaction::where('id', $lockedRequest->wallet_transaction_id)
                ->lockForUpdate()
                ->first();

            if ($walletTransaction) {
                $walletTransaction->markFailed($reason);
            }

            $wallet = Wallet::lockForOwner((int) $lockedRequest->user_id, (string) $lockedRequest->user_type);
            $refundAmount = (float) $lockedRequest->amount;
            $balanceBefore = (float) $wallet->available_balance;
            $wallet->refundWithdrawal($refundAmount);
            $balanceAfter = (float) $wallet->available_balance;

            WalletTransaction::createRefund(
                $wallet,
                $refundAmount,
                'Refund for rejected withdrawal: ' . $lockedRequest->reference,
                $walletTransaction?->id,
                $balanceBefore,
                $balanceAfter
            );

            return $balanceAfter;
        });
    }

    /**
     * Get withdrawal history
     */
    public function getWithdrawals(Request $request): JsonResponse
    {
        try {
            $agent = Auth::guard('agent')->user();

            if (!$agent) {
                return response()->json([
                    'success' => false,
                    'message' => 'Unauthorized'
                ], 401);
            }

            $perPage = min(max((int) $request->get('per_page', 20), 1), 100);

            $withdrawals = WithdrawalRequest::where('user_id', $agent->agent_id)
                ->where('user_type', 'agent')
                ->with('recipient')
                ->orderBy('created_at', 'desc')
                ->paginate($perPage);

            $formattedWithdrawals = collect($withdrawals->items())->map(function ($w) {
                return [
                    'id' => $w->id,
                    'amount' => (float) $w->amount,
                    'fee' => (float) $w->fee,
                    'net_amount' => (float) $w->net_amount,
                    'status' => $w->status,
                    'reference' => $w->reference,
                    'bank_name' => $w->recipient->bank_name ?? 'Unknown',
                    'account_number' => $w->recipient->masked_account_number ?? '****',
                    'failure_reason' => $w->failure_reason,
                    'processed_at' => $w->processed_at?->toIso8601String(),
                    'created_at' => $w->created_at->toIso8601String(),
                ];
            });

            return response()->json([
                'success' => true,
                'data' => [
                    'withdrawals' => $formattedWithdrawals,
                    'pagination' => [
                        'current_page' => $withdrawals->currentPage(),
                        'last_page' => $withdrawals->lastPage(),
                        'per_page' => $withdrawals->perPage(),
                        'total' => $withdrawals->total(),
                    ]
                ]
            ], 200);

        } catch (\Exception $e) {
            Log::error('Failed to fetch withdrawals: ' . $e->getMessage());
            return response()->json([
                'success' => false,
                'message' => 'An error occurred while fetching your withdrawal history. Please try again later.'
            ], 500);
        }
    }
}
