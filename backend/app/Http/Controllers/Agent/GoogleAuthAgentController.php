<?php

namespace App\Http\Controllers\Agent;

use App\Helpers\ChatSyncHelper;
use App\Http\Controllers\Controller;
use App\Models\Agent;
use App\Models\AgentInformation;
use App\Models\DeviceToken;
use App\Models\NotificationSetting;
use App\Models\Wallet;
use App\Services\WelcomeEmailService;
use Google\Client as GoogleClient;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class GoogleAuthAgentController extends Controller
{
    /**
     * Authenticate or register an Agent via Google OAuth ID token.
     */
    public function __invoke(Request $request)
    {
        try {
            $request->validate([
                'id_token' => 'required|string',
                'fcm_token' => 'nullable|string',
                'platform' => 'nullable|string|in:android,ios',
            ]);

            $payload = $this->verifyGoogleIdToken($request->id_token);
            if (!$payload) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Invalid or expired Google sign-in token.',
                    'error_code' => 'invalid_google_token',
                ], 401);
            }

            $email = strtolower(trim((string) ($payload['email'] ?? '')));
            $googleId = trim((string) ($payload['sub'] ?? ''));
            $emailVerified = ($payload['email_verified'] ?? false) === true ||
                ($payload['email_verified'] ?? '') === 'true';

            if ($email === '' || $googleId === '' || !$emailVerified) {
                return response()->json([
                    'status' => 'error',
                    'message' => 'Google account email must be verified.',
                    'error_code' => 'unverified_google_email',
                ], 422);
            }

            $fullName = trim((string) ($payload['name'] ?? ''));
            $firstName = trim((string) ($payload['given_name'] ?? ''));
            $lastName = trim((string) ($payload['family_name'] ?? ''));
            if ($firstName === '' && $fullName !== '') {
                $parts = preg_split('/\s+/', $fullName, 2);
                $firstName = $parts[0] ?? 'Agent';
                $lastName = $lastName !== '' ? $lastName : ($parts[1] ?? '');
            }
            if ($firstName === '') {
                $firstName = explode('@', $email)[0] ?: 'Agent';
            }

            $isNewAgent = false;

            $agent = DB::transaction(function () use (
                $googleId,
                $email,
                $firstName,
                $lastName,
                &$isNewAgent
            ) {
                $existing = Agent::where('google_id', $googleId)
                    ->orWhere('email', $email)
                    ->first();

                if ($existing) {
                    $existing->forceFill([
                        'google_id' => $existing->google_id ?: $googleId,
                        'auth_provider' => $existing->auth_provider ?: 'google',
                        'email_verified_at' => $existing->email_verified_at ?? now(),
                        'login_status' => 1,
                        'last_login' => now(),
                    ])->save();
                    return $existing;
                }

                $isNewAgent = true;
                do {
                    $agentId = str_pad((string) random_int(100000, 999999), 6, '0', STR_PAD_LEFT);
                } while (Agent::where('agent_id', $agentId)->exists());

                $created = Agent::create([
                    'agent_id' => $agentId,
                    'first_name' => $firstName,
                    'last_name' => $lastName,
                    'email' => $email,
                    'google_id' => $googleId,
                    'auth_provider' => 'google',
                    'phone' => '',
                    'password' => Hash::make(Str::random(48)),
                    'email_verified_at' => now(),
                    'login_status' => 1,
                    'last_login' => now(),
                ]);

                AgentInformation::firstOrCreate(
                    ['agent_id' => $created->agent_id],
                    [
                        'booking_fees' => 0,
                        'is_licensed' => false,
                        'agent_rank' => 0,
                        'experience_years' => 0,
                        'member_since' => now(),
                        'total_sales' => 0,
                        'average_rating' => 0.0,
                        'total_reviews' => 0,
                    ]
                );

                NotificationSetting::firstOrCreate(
                    [
                        'user_id' => $created->id,
                        'user_type' => 'agent',
                    ],
                    [
                        'push_notifications_enabled' => true,
                        'new_messages_enabled' => true,
                        'new_listings_enabled' => true,
                        'price_changes_enabled' => false,
                        'app_updates_enabled' => true,
                    ]
                );

                Wallet::firstOrCreate(
                    [
                        'user_id' => $created->agent_id,
                        'user_type' => 'agent',
                    ],
                    [
                        'available_balance' => 0.00,
                        'pending_balance' => 0.00,
                        'total_earned' => 0.00,
                        'total_withdrawn' => 0.00,
                        'currency' => 'NGN',
                    ]
                );

                $starterPlan = DB::table('agent_plans')->where('name', 'Starter')->first();
                if ($starterPlan) {
                    DB::table('paid_subscribers')->insert([
                        'agent_id' => $created->agent_id,
                        'plan_id' => $starterPlan->plan_id,
                        'start_date' => now(),
                        'end_date' => now()->addDays(30),
                        'upload_count' => 0,
                        'amount_paid' => 0.00,
                        'payment_method' => 'System',
                        'paystack_reference' => 'FREE_TRIAL_' . Str::random(10),
                        'status' => 'Active',
                        'created_at' => now(),
                        'updated_at' => now(),
                    ]);
                }

                return $created;
            });

            if ($request->filled('fcm_token')) {
                DeviceToken::updateOrCreate(
                    [
                        'tokenable_id' => $agent->id,
                        'tokenable_type' => 'agent',
                        'fcm_token' => $request->fcm_token,
                    ],
                    [
                        'platform' => $request->platform,
                        'last_seen_at' => now(),
                    ]
                );
            }

            $agent->load('information');
            $agentData = $agent->toArray();
            if ($agent->information) {
                $agentData['profile_picture_url'] = $agent->information->profile_picture_url;
            }

            if ($isNewAgent) {
                try {
                    ChatSyncHelper::syncProfile(
                        "agent_{$agent->agent_id}",
                        trim("{$agent->first_name} {$agent->last_name}"),
                        $agentData['profile_picture_url'] ?? null
                    );
                } catch (\Throwable $e) {
                    Log::warning('ChatSyncHelper failed after Agent Google signup: ' . $e->getMessage());
                }
            }

            $token = $agent->createToken('auth_token', ['agent'])->plainTextToken;
            $needsOnboarding = empty(trim((string) $agent->phone)) ||
                empty(trim((string) $agent->area)) ||
                empty(trim((string) $agent->agreed_to_terms_version));

            if ($isNewAgent && !$needsOnboarding) {
                WelcomeEmailService::sendAgentWelcomeIfNeeded($agent);
            }

            return response()->json([
                'status' => 'success',
                'token' => $token,
                'token_type' => 'Bearer',
                'user' => $agentData,
                'is_new_user' => $isNewAgent,
                'needs_onboarding' => $needsOnboarding,
            ], $isNewAgent ? 201 : 200);
        } catch (ValidationException $e) {
            return response()->json(['errors' => $e->errors()], 422);
        } catch (\Throwable $e) {
            Log::error('Agent Google Auth Error: ' . $e->getMessage());
            return response()->json([
                'status' => 'error',
                'message' => 'Google sign-in failed on server. Please try again.',
            ], 500);
        }
    }

    protected function verifyGoogleIdToken(string $idToken): ?array
    {
        $allowedClientIds = config('services.google.allowed_client_ids', []);
        $primaryClientId = config('services.google.client_id');
        if ($primaryClientId && !in_array($primaryClientId, $allowedClientIds, true)) {
            $allowedClientIds[] = $primaryClientId;
        }

        try {
            $client = new GoogleClient(['client_id' => $primaryClientId]);
            $payload = $client->verifyIdToken($idToken);
            if (!is_array($payload)) {
                return null;
            }

            $aud = (string) ($payload['aud'] ?? '');
            $azp = (string) ($payload['azp'] ?? '');
            $iss = (string) ($payload['iss'] ?? '');

            if (!in_array($iss, ['https://accounts.google.com', 'accounts.google.com'], true)) {
                return null;
            }
            if (!empty($allowedClientIds) && !in_array($aud, $allowedClientIds, true) && !in_array($azp, $allowedClientIds, true)) {
                return null;
            }

            return $payload;
        } catch (\Throwable $e) {
            Log::warning('Agent Google verifyIdToken rejected token: ' . $e->getMessage());
            return null;
        }
    }
}
