<?php

namespace App\Http\Controllers\Agent;

use App\Http\Controllers\Controller;
use App\Models\Wallet;
use App\Models\WalletTransaction;
use App\Services\WalletDepositService;
use Illuminate\Http\Request;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Validator;

class AgentWalletController extends Controller
{
    private const MIN_NET_DEPOSIT = 1000;
    private const MAX_DEPOSIT = 10000000;
    private const PAYSTACK_TIMEOUT_SECONDS = 15;
    /**
     * Get agent's wallet balance
     */
    public function getWallet(Request $request): JsonResponse
    {
        try {
            $agent = Auth::guard('agent')->user();

            if (!$agent) {
                return response()->json([
                    'success' => false,
                    'message' => 'Unauthorized'
                ], 401);
            }

            // Get or create wallet for agent
            $wallet = Wallet::getOrCreate($agent->agent_id, 'agent');

            // Real-time verification check
            $isNinVerified = (int) ($agent->nin_verification ?? 0) === 1 || 
                DB::table('verifications')
                    ->where('receiver_id', (string)$agent->id)
                    ->where('receiver_type', 'agent')
                    ->whereIn('type', ['nin', 'vnin'])
                    ->where('status', 'verified')
                    ->exists();

            $isBvnVerified = (int) ($agent->bvn_verification ?? 0) === 1 || 
                DB::table('verifications')
                    ->where('receiver_id', (string)$agent->id)
                    ->where('receiver_type', 'agent')
                    ->where('type', 'bvn')
                    ->where('status', 'verified')
                    ->exists();

            return response()->json([
                'success' => true,
                'message' => 'Wallet retrieved successfully',
                'data' => [
                    'wallet' => [
                        'id' => $wallet->id,
                        'available_balance' => (float) $wallet->available_balance,
                        'pending_balance' => (float) $wallet->pending_balance,
                        'total_balance' => (float) $wallet->total_balance,
                        'total_earned' => (float) $wallet->total_earned,
                        'total_withdrawn' => (float) $wallet->total_withdrawn,
                        'currency' => $wallet->currency,
                    ],
                    'agent' => [
                        'nin_verification' => $isNinVerified ? 1 : 0,
                        'bvn_verification' => $isBvnVerified ? 1 : 0,
                    ]
                ]
            ], 200);

        } catch (\Exception $e) {
            Log::error('Failed to retrieve wallet: ' . $e->getMessage());
            return response()->json([
                'success' => false,
                'message' => 'An error occurred while retrieving your wallet information. Please try again later.'
            ], 500);
        }
    }

    /**
     * Get agent's wallet transaction history
     */
    public function getTransactions(Request $request): JsonResponse
    {
        try {
            $agent = Auth::guard('agent')->user();

            if (!$agent) {
                return response()->json([
                    'success' => false,
                    'message' => 'Unauthorized'
                ], 401);
            }

            // Get wallet
            $wallet = Wallet::getOrCreate($agent->agent_id, 'agent');

            // Clamp pagination limit to protect DB memory
            $perPage = min(max((int) $request->get('per_page', 20), 1), 100);
            $type = $request->get('type'); // Filter by transaction type

            $query = WalletTransaction::where('wallet_id', $wallet->id)
                ->orderBy('created_at', 'desc');

            // Apply type filter if provided
            if (
                $type && in_array($type, [
                    WalletTransaction::TYPE_DEPOSIT,
                    WalletTransaction::TYPE_WITHDRAWAL,
                    WalletTransaction::TYPE_REFUND,
                    WalletTransaction::TYPE_ESCROW_RELEASE,
                    WalletTransaction::TYPE_ESCROW_HOLD,
                    WalletTransaction::TYPE_PLATFORM_FEE,
                ])
            ) {
                $query->where('transaction_type', $type);
            }

            $transactions = $query->paginate($perPage);

            // Format transactions for response
            $formattedTransactions = collect($transactions->items())->map(function ($tx) {
                return [
                    'id' => $tx->id,
                    'type' => $tx->transaction_type,
                    'amount' => (float) $tx->amount,
                    'fee' => (float) $tx->fee,
                    'net_amount' => (float) $tx->net_amount,
                    'balance_before' => (float) $tx->balance_before,
                    'balance_after' => (float) $tx->balance_after,
                    'currency' => $tx->currency,
                    'reference' => $tx->reference,
                    'status' => $tx->status,
                    'description' => $tx->description,
                    'is_credit' => $tx->isCredit(),
                    'created_at' => $tx->created_at->toIso8601String(),
                ];
            });

            return response()->json([
                'success' => true,
                'message' => 'Transactions retrieved successfully',
                'data' => [
                    'transactions' => $formattedTransactions,
                    'pagination' => [
                        'current_page' => $transactions->currentPage(),
                        'last_page' => $transactions->lastPage(),
                        'per_page' => $transactions->perPage(),
                        'total' => $transactions->total(),
                    ]
                ]
            ], 200);

        } catch (\Exception $e) {
            Log::error('Failed to retrieve transactions: ' . $e->getMessage());
            return response()->json([
                'success' => false,
                'message' => 'An error occurred while retrieving your transactions. Please try again later.'
            ], 500);
        }
    }

    /**
     * Get single transaction details
     */
    public function getTransactionDetails(Request $request, $id): JsonResponse
    {
        try {
            $agent = Auth::guard('agent')->user();

            if (!$agent) {
                return response()->json([
                    'success' => false,
                    'message' => 'Unauthorized'
                ], 401);
            }

            // Get wallet
            $wallet = Wallet::getOrCreate($agent->agent_id, 'agent');

            // Find transaction
            $tx = WalletTransaction::where('wallet_id', $wallet->id)
                ->where('id', $id)
                ->first();

            if (!$tx) {
                return response()->json([
                    'success' => false,
                    'message' => 'Transaction not found'
                ], 404);
            }

            return response()->json([
                'success' => true,
                'message' => 'Transaction details retrieved successfully',
                'data' => [
                    'id' => $tx->id,
                    'type' => $tx->transaction_type,
                    'amount' => (float) $tx->amount,
                    'fee' => (float) $tx->fee,
                    'net_amount' => (float) $tx->net_amount,
                    'balance_before' => (float) $tx->balance_before,
                    'balance_after' => (float) $tx->balance_after,
                    'currency' => $tx->currency,
                    'reference' => $tx->reference,
                    'paystack_reference' => $tx->paystack_reference,
                    'status' => $tx->status,
                    'description' => $tx->description,
                    'is_credit' => $tx->isCredit(),
                    'created_at' => $tx->created_at->toIso8601String(),
                    'updated_at' => $tx->updated_at->toIso8601String(),
                ]
            ], 200);

        } catch (\Exception $e) {
            Log::error('Failed to retrieve transaction details: ' . $e->getMessage());
            return response()->json([
                'success' => false,
                'message' => 'An error occurred while retrieving transaction details. Please try again later.'
            ], 500);
        }
    }

    /**
     * Get wallet summary stats
     */
    public function getSummary(Request $request): JsonResponse
    {
        try {
            $agent = Auth::guard('agent')->user();

            if (!$agent) {
                return response()->json([
                    'success' => false,
                    'message' => 'Unauthorized'
                ], 401);
            }

            $wallet = Wallet::getOrCreate($agent->agent_id, 'agent');

            // Get recent transaction counts
            $last30Days = now()->subDays(30);

            $depositCount = WalletTransaction::where('wallet_id', $wallet->id)
                ->where('transaction_type', WalletTransaction::TYPE_DEPOSIT)
                ->where('status', WalletTransaction::STATUS_SUCCESS)
                ->where('created_at', '>=', $last30Days)
                ->count();

            $withdrawalCount = WalletTransaction::where('wallet_id', $wallet->id)
                ->where('transaction_type', WalletTransaction::TYPE_WITHDRAWAL)
                ->where('status', WalletTransaction::STATUS_SUCCESS)
                ->where('created_at', '>=', $last30Days)
                ->count();

            $earnedThisMonth = WalletTransaction::where('wallet_id', $wallet->id)
                ->whereIn('transaction_type', [
                    WalletTransaction::TYPE_DEPOSIT,
                    WalletTransaction::TYPE_ESCROW_RELEASE,
                ])
                ->where('status', WalletTransaction::STATUS_SUCCESS)
                ->where('created_at', '>=', $last30Days)
                ->sum('net_amount');

            $withdrawnThisMonth = WalletTransaction::where('wallet_id', $wallet->id)
                ->where('transaction_type', WalletTransaction::TYPE_WITHDRAWAL)
                ->where('status', WalletTransaction::STATUS_SUCCESS)
                ->where('created_at', '>=', $last30Days)
                ->sum('net_amount');

            return response()->json([
                'success' => true,
                'message' => 'Summary retrieved successfully',
                'data' => [
                    'available_balance' => (float) $wallet->available_balance,
                    'pending_balance' => (float) $wallet->pending_balance,
                    'total_earned' => (float) $wallet->total_earned,
                    'total_withdrawn' => (float) $wallet->total_withdrawn,
                    'earned_this_month' => (float) $earnedThisMonth,
                    'withdrawn_this_month' => (float) $withdrawnThisMonth,
                    'deposit_count_this_month' => $depositCount,
                    'withdrawal_count_this_month' => $withdrawalCount,
                ]
            ], 200);

        } catch (\Exception $e) {
            Log::error('Failed to retrieve wallet summary: ' . $e->getMessage());
            return response()->json([
                'success' => false,
                'message' => 'An error occurred while retrieving your wallet summary. Please try again later.'
            ], 500);
        }
    }

    /**
     * Initialize deposit transaction
     */
    public function initializeDeposit(Request $request): JsonResponse
    {
        $agent = Auth::guard('agent')->user();
        if (!$agent) {
            return response()->json([
                'success' => false,
                'message' => 'Unauthorized'
            ], 401);
        }

        $validator = Validator::make($request->all(), [
            'amount' => [
                'required',
                'numeric',
                'regex:/^\d+(\.\d{1,2})?$/',
                'min:' . self::MIN_NET_DEPOSIT,
                'max:' . self::MAX_DEPOSIT,
            ],
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => $validator->errors()->first(),
                'errors' => $validator->errors(),
            ], 422);
        }

        try {
            $amount = round((float) $request->amount, 2);
            $platformFee = Wallet::currentPlatformFee(0.0);

            $amountKobo = Wallet::toKobo($amount);
            $feeKobo = Wallet::toKobo($platformFee);
            $minNetKobo = Wallet::toKobo(self::MIN_NET_DEPOSIT);

            if (($amountKobo - $feeKobo) < $minNetKobo) {
                return response()->json([
                    'success' => false,
                    'message' => 'Minimum net credit must be ₦1,000. Required deposit: ₦' . number_format(self::MIN_NET_DEPOSIT + $platformFee, 2)
                ], 400);
            }

            $reference = WalletTransaction::generateReference('DEP');

            $response = Http::timeout(self::PAYSTACK_TIMEOUT_SECONDS)
                ->withHeaders([
                    'Authorization' => 'Bearer ' . config('services.paystack.secret_key'),
                    'Content-Type' => 'application/json',
                ])->post('https://api.paystack.co/transaction/initialize', [
                    'email' => $agent->email,
                    'amount' => $amountKobo,
                    'currency' => 'NGN',
                    'reference' => $reference,
                    'callback_url' => 'https://standard.paystack.co/close',
                    'metadata' => [
                        'agent_id' => (int) $agent->agent_id,
                        'type' => 'wallet_deposit',
                        'wallet_amount' => $amount,
                    ],
                ]);

            if ($response->successful() && !empty($response->json('data.authorization_url'))) {
                return response()->json([
                    'success' => true,
                    'message' => 'Deposit initialized successfully',
                    'data' => $response->json('data')
                ], 200);
            }

            Log::error('Paystack Deposit Init Error: ' . $response->body());
            return response()->json([
                'success' => false,
                'message' => 'Failed to initialize deposit'
            ], 400);

        } catch (\Exception $e) {
            Log::error('Deposit Init Exception: ' . $e->getMessage());
            return response()->json([
                'success' => false,
                'message' => 'An error occurred while initializing your deposit. Please try again later.'
            ], 500);
        }
    }

    /**
     * Verify deposit transaction
     */
    public function verifyDeposit(Request $request, WalletDepositService $depositService): JsonResponse
    {
        $agent = Auth::guard('agent')->user();
        if (!$agent) {
            return response()->json([
                'success' => false,
                'message' => 'Unauthorized'
            ], 401);
        }

        $validator = Validator::make($request->all(), [
            'reference' => ['required', 'string', 'max:100', 'regex:/^[A-Za-z0-9_\-\.]+$/'],
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Invalid payment reference',
                'errors' => $validator->errors(),
            ], 422);
        }

        $reference = trim((string) $request->reference);

        $lockKey = 'verify_deposit_' . $reference;
        $lock = Cache::lock($lockKey, 20);

        if (!$lock->get()) {
            return response()->json([
                'success' => false,
                'message' => 'Deposit is currently being verified. Please wait a moment.'
            ], 429);
        }

        try {
            // Fast path: if webhook already settled this deposit for this agent, avoid redundant Paystack roundtrip.
            $alreadyProcessed = WalletTransaction::where('paystack_reference', $reference)
                ->where('transaction_type', WalletTransaction::TYPE_DEPOSIT)
                ->first();

            if ($alreadyProcessed) {
                if ((int) $alreadyProcessed->user_id !== (int) $agent->agent_id) {
                    return response()->json([
                        'success' => false,
                        'message' => 'This payment reference does not belong to your account',
                    ], 403);
                }

                $wallet = Wallet::getOrCreate((int) $agent->agent_id, 'agent');
                return response()->json([
                    'success' => true,
                    'message' => 'Transaction already processed',
                    'data' => [
                        'new_balance' => (float) $wallet->available_balance,
                        'gross_amount' => round((float) $alreadyProcessed->amount + (float) $alreadyProcessed->fee, 2),
                        'platform_fee' => (float) $alreadyProcessed->fee,
                        'net_amount' => (float) $alreadyProcessed->net_amount,
                    ],
                ], 200);
            }

            // 1. Verify with Paystack using authoritative reference endpoint
            $response = Http::timeout(self::PAYSTACK_TIMEOUT_SECONDS)
                ->withHeaders([
                    'Authorization' => 'Bearer ' . config('services.paystack.secret_key'),
                ])->get('https://api.paystack.co/transaction/verify/' . rawurlencode($reference));

            if (!$response->successful() || $response->json('data.status') !== 'success') {
                return response()->json([
                    'success' => false,
                    'message' => 'Payment verification failed'
                ], 400);
            }

            $data = $response->json('data');
            $result = $depositService->settlePaystackDeposit(
                is_array($data) ? $data : [],
                (int) $agent->agent_id,
                'agent_app'
            );

            return response()->json([
                'success' => $result['status'] !== 'rejected',
                'message' => $result['message'],
                'data' => $result['data'] ?? null,
            ], $result['http_code']);

        } catch (\Exception $e) {
            Log::error('Deposit Verify Exception: ' . $e->getMessage());
            return response()->json([
                'success' => false,
                'message' => 'An error occurred while verifying your deposit. Please contact support if your payment was successful.'
            ], 500);
        } finally {
            $lock->release();
        }
    }
}
