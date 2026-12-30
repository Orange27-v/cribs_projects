<?php

namespace App\Http\Controllers\Agent;

use App\Http\Controllers\Controller;
use App\Mail\SubscriptionActivatedMail;
use App\Models\AgentPlan;
use App\Services\FCMService;
use Google\Client;
use Google\Service\AndroidPublisher;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;

class GoogleBillingController extends Controller
{
    /**
     * Map Google Product IDs to Database Plan IDs.
     */
    protected $productMapping = [
        'cribs_agent_basic' => 1,
        'cribs_agent_standard' => 2,
        'cribs_agent_premium' => 3,
    ];

    /**
     * Subscription v2 states that still grant access before expiryTime.
     */
    private const ALLOWED_V2_STATES = [
        'SUBSCRIPTION_STATE_ACTIVE',
        'SUBSCRIPTION_STATE_IN_GRACE_PERIOD',
        'SUBSCRIPTION_STATE_CANCELED',
    ];

    /**
     * Verify a Google Play Subscription or one-time purchase.
     */
    public function verifySubscription(Request $request)
    {
        $request->validate([
            'purchaseToken' => 'required|string',
            'productId' => 'required|string',
        ]);

        $purchaseToken = trim($request->purchaseToken);
        $productId = trim($request->productId);
        $agent = Auth::user();

        if (!$agent || !$agent->agent_id) {
            return response()->json([
                'success' => false,
                'message' => 'Authenticated agent profile not found.',
            ], 401);
        }

        Log::info('GoogleBilling: Starting verification', [
            'productId' => $productId,
            'purchaseToken' => substr($purchaseToken, 0, 20) . '...',
            'agent_id' => $agent->agent_id,
        ]);

        if (!isset($this->productMapping[$productId])) {
            Log::error("GoogleBilling: Unmapped productId: $productId");
            return response()->json([
                'success' => false,
                'message' => 'Invalid product identifier.',
            ], 422);
        }

        $planId = $this->productMapping[$productId];
        $plan = AgentPlan::find($planId);
        if (!$plan) {
            return response()->json([
                'success' => false,
                'message' => 'Plan not found.',
            ], 404);
        }

        try {
            $serviceAccountPath = storage_path('app/google-service-account.json');
            if (!file_exists($serviceAccountPath)) {
                Log::error("GoogleBilling: Service account file missing at: $serviceAccountPath");
                return response()->json([
                    'success' => false,
                    'message' => 'Server configuration error.',
                ], 500);
            }

            $client = new Client();
            $client->setAuthConfig($serviceAccountPath);
            $client->addScope(AndroidPublisher::ANDROIDPUBLISHER);
            $service = new AndroidPublisher($client);

            $packagesToTry = array_values(array_unique(array_filter([
                config('app.android_package_name', 'com.cribsarena.cribsagent'),
                'com.cribsarena.cribsagent',
                'com.cribsarena.agents',
            ])));

            $verification = null;
            foreach ($packagesToTry as $pkg) {
                $verification = $this->verifyWithPackage($service, $pkg, $productId, $purchaseToken);
                if ($verification !== null) {
                    break;
                }
            }

            if ($verification === null) {
                Log::error('GoogleBilling: All package verification paths exhausted.', [
                    'productId' => $productId,
                ]);
                return response()->json([
                    'success' => false,
                    'message' => 'Google Play could not find this purchase. Ensure you are signed in with the same Google Account that made the purchase.',
                ], 404);
            }

            if (!empty($verification['rejected'])) {
                return response()->json([
                    'success' => false,
                    'message' => $verification['rejectionMessage'] ?? 'Purchase is not active.',
                ], $verification['statusCode'] ?? 400);
            }

            $expiryMillis = (int) $verification['expiryMillis'];
            if ($expiryMillis <= (time() * 1000)) {
                Log::warning('GoogleBilling: Purchase expired at ' . date('Y-m-d H:i:s', (int) ($expiryMillis / 1000)));
                return response()->json([
                    'success' => false,
                    'message' => 'This Google Play subscription has already expired.',
                ], 400);
            }

            $endDate = date('Y-m-d H:i:s', (int) ($expiryMillis / 1000));
            $ackState = (int) $verification['ackState'];
            $isSubscription = (bool) $verification['isSubscription'];
            $packageName = $verification['packageName'];

            DB::beginTransaction();
            try {
                // Lock matching token records to avoid races with RTDN webhooks or double taps.
                $tokenRecords = DB::table('paid_subscribers')
                    ->where('paystack_reference', $purchaseToken)
                    ->orderBy('created_at', 'desc')
                    ->lockForUpdate()
                    ->get();

                $otherAgentActive = $tokenRecords->first(function ($row) use ($agent) {
                    return (string) $row->agent_id !== (string) $agent->agent_id &&
                        strtolower((string) $row->status) === 'active' &&
                        strtotime((string) $row->end_date) > time();
                });

                if ($otherAgentActive) {
                    DB::rollBack();
                    return response()->json([
                        'success' => false,
                        'message' => 'This Google Play purchase is already linked to another Cribs Agents account.',
                    ], 409);
                }

                $sameCycle = $tokenRecords->first(function ($row) use ($agent, $endDate) {
                    return (string) $row->agent_id === (string) $agent->agent_id &&
                        (string) $row->end_date === $endDate;
                });

                $isNewActivation = false;

                if ($sameCycle) {
                    if (strtolower((string) $sameCycle->status) !== 'active') {
                        DB::table('paid_subscribers')
                            ->where('agent_id', $agent->agent_id)
                            ->where('status', 'Active')
                            ->update(['status' => 'Expired', 'updated_at' => now()]);

                        DB::table('paid_subscribers')
                            ->where('subscription_id', $sameCycle->subscription_id)
                            ->update([
                                'status' => 'Active',
                                'updated_at' => now(),
                            ]);
                    }
                    Log::info('GoogleBilling: Purchase cycle already recorded (idempotent).');
                } else {
                    $isNewActivation = true;
                    Log::info('GoogleBilling: Recording new subscription cycle.', [
                        'agent_id' => $agent->agent_id,
                        'plan_id' => $planId,
                        'end_date' => $endDate,
                    ]);

                    DB::table('paid_subscribers')
                        ->where('agent_id', $agent->agent_id)
                        ->where('status', 'Active')
                        ->update([
                            'status' => 'Expired',
                            'updated_at' => now(),
                        ]);

                    DB::table('paid_subscribers')->insert([
                        'agent_id' => $agent->agent_id,
                        'plan_id' => $planId,
                        'start_date' => now(),
                        'end_date' => $endDate,
                        'upload_count' => 0,
                        'amount_paid' => $plan->price,
                        'payment_method' => 'Google Play',
                        'paystack_reference' => $purchaseToken,
                        'status' => 'Active',
                        'created_at' => now(),
                        'updated_at' => now(),
                    ]);

                    $platformFee = DB::table('platform_settings')
                        ->where('key_name', 'platform_fee')
                        ->value('value') ?? 300.00;

                    DB::table('platform_fee_logs')->insert([
                        'transaction_reference' => substr($purchaseToken, 0, 120) . '_' . $expiryMillis,
                        'source_app' => 'agent_app',
                        'user_id' => $agent->agent_id,
                        'amount' => $platformFee,
                        'description' => "Platform fee for {$plan->name} (Google Play)",
                        'created_at' => now(),
                    ]);

                    DB::table('notifications')->insert([
                        'receiver_id' => $agent->agent_id,
                        'receiver_type' => 'agent',
                        'type' => 'subscription',
                        'title' => 'Plan Activated',
                        'body' => "Your {$plan->name} plan is now active until " . date('M d, Y', (int) ($expiryMillis / 1000)),
                        'is_read' => 0,
                        'created_at' => now(),
                        'updated_at' => now(),
                    ]);
                }

                // Acknowledge purchase on Google Play to prevent auto-refund after 3 days.
                if ($ackState === 0) {
                    try {
                        if ($isSubscription) {
                            $ackReq = new \Google\Service\AndroidPublisher\SubscriptionPurchasesAcknowledgeRequest();
                            $service->purchases_subscriptions->acknowledge($packageName, $productId, $purchaseToken, $ackReq);
                        } else {
                            $ackReq = new \Google\Service\AndroidPublisher\ProductPurchasesAcknowledgeRequest();
                            $service->purchases_products->acknowledge($packageName, $productId, $purchaseToken, $ackReq);
                        }
                        Log::info('GoogleBilling: Acknowledged purchase on Google Play.');
                    } catch (\Exception $ackError) {
                        Log::warning('GoogleBilling: Acknowledgment failed: ' . $ackError->getMessage());
                    }
                }

                DB::commit();

                if ($isNewActivation) {
                    $this->sendActivationNotices($agent, $plan, $endDate, $purchaseToken);
                }

                return response()->json([
                    'success' => true,
                    'message' => 'Subscription verified and activated.',
                    'expiry_date' => $endDate,
                ]);
            } catch (\Exception $dbError) {
                DB::rollBack();
                Log::error('GoogleBilling: DB Error: ' . $dbError->getMessage());
                return response()->json([
                    'success' => false,
                    'message' => 'Database sync failed.',
                ], 500);
            }
        } catch (\Exception $e) {
            Log::error('GoogleBilling: Critical error: ' . $e->getMessage());
            return response()->json([
                'success' => false,
                'message' => 'Could not verify Google Play purchase right now. Please try again.',
            ], 500);
        }
    }

    /**
     * Attempts verification with v2 subscriptions, legacy v1 subscriptions, then one-time products.
     */
    private function verifyWithPackage(
        AndroidPublisher $service,
        string $packageName,
        string $productId,
        string $purchaseToken
    ): ?array {
        // Path A: Modern Subscriptions v2 (Billing Library 5+)
        try {
            $subV2 = $service->purchases_subscriptionsv2->get($packageName, $purchaseToken);
            $lineItems = $subV2->getLineItems();
            $item = !empty($lineItems) ? $lineItems[0] : null;
            if (!$item) {
                return null;
            }

            $actualProductId = (string) $item->getProductId();
            if ($actualProductId !== '' && $actualProductId !== $productId) {
                Log::warning('GoogleBilling: Product mismatch on v2 purchase', [
                    'expected' => $productId,
                    'actual' => $actualProductId,
                ]);
                return [
                    'rejected' => true,
                    'statusCode' => 422,
                    'rejectionMessage' => 'Selected plan does not match your Google Play purchase.',
                ];
            }

            $state = (string) $subV2->getSubscriptionState();
            if (!in_array($state, self::ALLOWED_V2_STATES, true)) {
                return [
                    'rejected' => true,
                    'statusCode' => $state === 'SUBSCRIPTION_STATE_PENDING' ? 402 : 400,
                    'rejectionMessage' => $state === 'SUBSCRIPTION_STATE_PENDING'
                        ? 'Payment is still pending with Google Play.'
                        : 'This Google Play subscription is no longer active.',
                ];
            }

            $expiryMillis = (int) (strtotime((string) $item->getExpiryTime()) * 1000);
            $ackState = $subV2->getAcknowledgementState() === 'ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED' ? 1 : 0;

            return [
                'rejected' => false,
                'packageName' => $packageName,
                'isSubscription' => true,
                'expiryMillis' => $expiryMillis,
                'ackState' => $ackState,
            ];
        } catch (\Exception $e) {
            Log::warning("GoogleBilling: [v2] failed for $packageName: " . $e->getMessage());
        }

        // Path B: Legacy Subscriptions v1
        try {
            $subV1 = $service->purchases_subscriptions->get($packageName, $productId, $purchaseToken);
            $paymentState = method_exists($subV1, 'getPaymentState') ? $subV1->getPaymentState() : null;
            if ($paymentState === 0) {
                return [
                    'rejected' => true,
                    'statusCode' => 402,
                    'rejectionMessage' => 'Payment is still pending with Google Play.',
                ];
            }

            $expiryMillis = method_exists($subV1, 'getExpiryTimeMillis')
                ? (int) $subV1->getExpiryTimeMillis()
                : (int) ($subV1->expiryTimeMillis ?? 0);
            $ackState = method_exists($subV1, 'getAcknowledgementState')
                ? (int) $subV1->getAcknowledgementState()
                : (int) ($subV1->acknowledgementState ?? 0);

            return [
                'rejected' => false,
                'packageName' => $packageName,
                'isSubscription' => true,
                'expiryMillis' => $expiryMillis,
                'ackState' => $ackState,
            ];
        } catch (\Exception $e) {
            Log::warning("GoogleBilling: [v1] failed for $packageName: " . $e->getMessage());
        }

        // Path C: One-time / Prepaid in-app product
        try {
            $prod = $service->purchases_products->get($packageName, $productId, $purchaseToken);
            $purchaseState = (int) $prod->getPurchaseState();
            if ($purchaseState !== 0) {
                return [
                    'rejected' => true,
                    'statusCode' => $purchaseState === 2 ? 402 : 400,
                    'rejectionMessage' => $purchaseState === 2
                        ? 'Payment is still pending with Google Play.'
                        : 'This purchase was cancelled or refunded.',
                ];
            }

            return [
                'rejected' => false,
                'packageName' => $packageName,
                'isSubscription' => false,
                'expiryMillis' => (time() * 1000) + (30 * 24 * 60 * 60 * 1000),
                'ackState' => (int) $prod->getAcknowledgementState(),
            ];
        } catch (\Exception $e) {
            Log::warning("GoogleBilling: [product] failed for $packageName: " . $e->getMessage());
            return null;
        }
    }

    private function sendActivationNotices($agent, AgentPlan $plan, string $endDate, string $purchaseToken): void
    {
        try {
            $fcmService = new FCMService();
            $fcmService->sendToUserOrAgent(
                $agent->agent_id,
                'agent',
                'Plan Activated',
                "Your {$plan->name} plan is now active.",
                ['type' => 'subscription']
            );
        } catch (\Exception $e) {
            Log::warning('GoogleBilling: FCM dispatch failed: ' . $e->getMessage());
        }

        if (!empty($agent->email)) {
            try {
                Mail::to($agent->email)->send(new SubscriptionActivatedMail([
                    'name' => $agent->first_name ?? 'Agent',
                    'plan_name' => $plan->name,
                    'amount' => $plan->price,
                    'start_date' => now()->format('Y-m-d'),
                    'end_date' => date('Y-m-d', strtotime($endDate)),
                    'reference' => substr($purchaseToken, 0, 32),
                ]));
            } catch (\Exception $e) {
                Log::warning('GoogleBilling: Mail dispatch failed: ' . $e->getMessage());
            }
        }
    }
}
