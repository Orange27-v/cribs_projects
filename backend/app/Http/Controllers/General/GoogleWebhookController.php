<?php

namespace App\Http\Controllers\General;

use App\Http\Controllers\Controller;
use App\Models\AgentPlan;
use Google\Client;
use Google\Service\AndroidPublisher;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;

class GoogleWebhookController extends Controller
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
     * Active/grace/canceled-before-expiry states in Subscriptions v2.
     */
    private const ALLOWED_V2_STATES = [
        'SUBSCRIPTION_STATE_ACTIVE',
        'SUBSCRIPTION_STATE_IN_GRACE_PERIOD',
        'SUBSCRIPTION_STATE_CANCELED',
    ];

    /**
     * Handle RTDN Webhook from Google Cloud Pub/Sub.
     */
    public function handleRTDN(Request $request)
    {
        Log::info('Google Webhook RTDN: Request received.');

        try {
            $messageData = $request->input('message.data');
            if (!$messageData) {
                Log::warning('Google Webhook RTDN: Missing message.data in payload.');
                return response()->json(['status' => 'ignored'], 200);
            }

            $decodedJson = base64_decode((string) $messageData, true);
            $notification = is_string($decodedJson) ? json_decode($decodedJson, true) : null;

            if (!is_array($notification)) {
                Log::error('Google Webhook RTDN: Failed to decode JSON payload.');
                return response()->json(['status' => 'error'], 200);
            }

            if (!isset($notification['subscriptionNotification'])) {
                Log::info('Google Webhook RTDN: Non-subscription notification ignored.');
                return response()->json(['status' => 'ok'], 200);
            }

            $subNotif = $notification['subscriptionNotification'];
            $notificationType = (int) ($subNotif['notificationType'] ?? 0);
            $purchaseToken = trim((string) ($subNotif['purchaseToken'] ?? ''));
            $productId = trim((string) ($subNotif['subscriptionId'] ?? ''));
            $payloadPackage = trim((string) ($notification['packageName'] ?? ''));

            if ($purchaseToken === '' || $productId === '') {
                Log::error('Google Webhook RTDN: Missing purchaseToken or subscriptionId.');
                return response()->json(['status' => 'error'], 200);
            }

            // 1 = RECOVERED, 2 = RENEWED, 4 = PURCHASED, 7 = RESTARTED
            if (in_array($notificationType, [1, 2, 4, 7], true)) {
                $this->processSubscription($productId, $purchaseToken, $payloadPackage);
            } elseif (in_array($notificationType, [12, 13], true)) {
                // 12 = REVOKED, 13 = EXPIRED
                $this->expireSubscriptionByToken($purchaseToken, $notificationType);
            } else {
                Log::info("Google Webhook RTDN: Ignoring notificationType $notificationType");
            }

            return response()->json(['status' => 'success'], 200);
        } catch (\Exception $e) {
            Log::error('Google Webhook RTDN Exception: ' . $e->getMessage());
            return response()->json(['status' => 'error_handled'], 200);
        }
    }

    private function expireSubscriptionByToken(string $purchaseToken, int $notificationType): void
    {
        $affected = DB::table('paid_subscribers')
            ->where('paystack_reference', $purchaseToken)
            ->where('status', 'Active')
            ->update([
                'status' => 'Expired',
                'updated_at' => now(),
            ]);

        Log::info("Google Webhook RTDN: Marked $affected subscription(s) Expired for notificationType $notificationType");
    }

    private function processSubscription(
        string $productId,
        string $purchaseToken,
        string $payloadPackage = ''
    ): void {
        if (!isset($this->productMapping[$productId])) {
            Log::error("Google Webhook RTDN: Unmapped productId: $productId");
            return;
        }

        $planId = $this->productMapping[$productId];
        $plan = AgentPlan::find($planId);
        if (!$plan) {
            Log::error("Google Webhook RTDN: Plan ID $planId not found.");
            return;
        }

        $serviceAccountPath = storage_path('app/google-service-account.json');
        if (!file_exists($serviceAccountPath)) {
            Log::error('Google Webhook RTDN: Service account file not found.');
            return;
        }

        $client = new Client();
        $client->setAuthConfig($serviceAccountPath);
        $client->addScope(AndroidPublisher::ANDROIDPUBLISHER);
        $service = new AndroidPublisher($client);

        $packagesToTry = array_values(array_unique(array_filter([
            $payloadPackage,
            config('app.android_package_name', 'com.cribsarena.cribsagent'),
            'com.cribsarena.cribsagent',
            'com.cribsarena.agents',
        ])));

        $verified = null;
        foreach ($packagesToTry as $pkg) {
            $verified = $this->fetchSubscriptionDetails($service, $pkg, $productId, $purchaseToken);
            if ($verified !== null) {
                break;
            }
        }

        if ($verified === null || !empty($verified['inactive'])) {
            return;
        }

        $expiryMillis = (int) $verified['expiryMillis'];
        if ($expiryMillis <= (time() * 1000)) {
            Log::warning('Google Webhook RTDN: Subscription expired at ' . date('Y-m-d H:i:s', (int) ($expiryMillis / 1000)));
            return;
        }

        $endDate = date('Y-m-d H:i:s', (int) ($expiryMillis / 1000));
        $ackState = (int) $verified['ackState'];
        $usedPackage = $verified['packageName'];

        // Find original subscriber bound to this purchase token (created_at works cleanly regardless of PK column).
        $existingSub = DB::table('paid_subscribers')
            ->where('paystack_reference', $purchaseToken)
            ->orderBy('created_at', 'asc')
            ->first();

        if (!$existingSub) {
            Log::warning('Google Webhook RTDN: No existing subscriber found for token: ' . substr($purchaseToken, 0, 20) . '...');
            return;
        }

        $agentId = $existingSub->agent_id;

        DB::beginTransaction();
        try {
            $processedRecord = DB::table('paid_subscribers')
                ->where('paystack_reference', $purchaseToken)
                ->where('end_date', $endDate)
                ->lockForUpdate()
                ->first();

            if (!$processedRecord) {
                Log::info("Google Webhook RTDN: Recording new cycle for Agent $agentId");

                DB::table('paid_subscribers')
                    ->where('agent_id', $agentId)
                    ->where('status', 'Active')
                    ->update([
                        'status' => 'Expired',
                        'updated_at' => now(),
                    ]);

                DB::table('paid_subscribers')->insert([
                    'agent_id' => $agentId,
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
                    'transaction_reference' => substr($purchaseToken, 0, 120) . '_rtdn_' . $expiryMillis,
                    'source_app' => 'agent_app',
                    'user_id' => $agentId,
                    'amount' => $platformFee,
                    'description' => "Platform fee for {$plan->name} (Google Play Auto-Renewal)",
                    'created_at' => now(),
                ]);

                DB::table('notifications')->insert([
                    'receiver_id' => $agentId,
                    'receiver_type' => 'agent',
                    'type' => 'subscription',
                    'title' => 'Plan Renewed',
                    'body' => "Your {$plan->name} plan has automatically renewed until " . date('M d, Y', (int) ($expiryMillis / 1000)),
                    'is_read' => 0,
                    'created_at' => now(),
                    'updated_at' => now(),
                ]);
            } else {
                Log::info('Google Webhook RTDN: Subscription cycle already processed (idempotent).');
            }

            if ($ackState === 0) {
                try {
                    $acknowledgeRequest = new \Google\Service\AndroidPublisher\SubscriptionPurchasesAcknowledgeRequest();
                    $service->purchases_subscriptions->acknowledge(
                        $usedPackage,
                        $productId,
                        $purchaseToken,
                        $acknowledgeRequest
                    );
                    Log::info('Google Webhook RTDN: Acknowledged purchase.');
                } catch (\Exception $ackError) {
                    Log::warning('Google Webhook RTDN: Acknowledge failed: ' . $ackError->getMessage());
                }
            }

            DB::commit();
        } catch (\Exception $dbError) {
            DB::rollBack();
            Log::error('Google Webhook RTDN Database Error: ' . $dbError->getMessage());
        }
    }

    private function fetchSubscriptionDetails(
        AndroidPublisher $service,
        string $packageName,
        string $productId,
        string $purchaseToken
    ): ?array {
        try {
            $subV2 = $service->purchases_subscriptionsv2->get($packageName, $purchaseToken);
            $lineItems = $subV2->getLineItems();
            $item = !empty($lineItems) ? $lineItems[0] : null;
            if (!$item) {
                return null;
            }

            $state = (string) $subV2->getSubscriptionState();
            if (!in_array($state, self::ALLOWED_V2_STATES, true)) {
                return ['inactive' => true];
            }

            return [
                'inactive' => false,
                'packageName' => $packageName,
                'expiryMillis' => (int) (strtotime((string) $item->getExpiryTime()) * 1000),
                'ackState' => $subV2->getAcknowledgementState() === 'ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED' ? 1 : 0,
            ];
        } catch (\Exception $e) {
            Log::warning("Google Webhook RTDN [v2] failed for $packageName: " . $e->getMessage());
        }

        try {
            $subV1 = $service->purchases_subscriptions->get($packageName, $productId, $purchaseToken);
            return [
                'inactive' => false,
                'packageName' => $packageName,
                'expiryMillis' => method_exists($subV1, 'getExpiryTimeMillis')
                    ? (int) $subV1->getExpiryTimeMillis()
                    : (int) ($subV1->expiryTimeMillis ?? 0),
                'ackState' => method_exists($subV1, 'getAcknowledgementState')
                    ? (int) $subV1->getAcknowledgementState()
                    : (int) ($subV1->acknowledgementState ?? 0),
            ];
        } catch (\Exception $e) {
            Log::warning("Google Webhook RTDN [v1] failed for $packageName: " . $e->getMessage());
            return null;
        }
    }
}
