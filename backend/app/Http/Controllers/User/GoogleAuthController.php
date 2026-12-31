<?php

namespace App\Http\Controllers\User;

use App\Helpers\ChatSyncHelper;
use App\Http\Controllers\Controller;
use App\Models\DeviceToken;
use App\Models\NotificationSetting;
use App\Models\User;
use App\Services\WelcomeEmailService;
use Google\Client as GoogleClient;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class GoogleAuthController extends Controller
{
    /**
     * Authenticate or register a user strictly via a Google Sign-In ID token.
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
                    'error' => 'Invalid or expired Google sign-in token.',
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
                    'error' => 'Google account email must be verified.',
                    'error_code' => 'unverified_google_email',
                ], 422);
            }

            $fullName = trim((string) ($payload['name'] ?? ''));
            $firstName = trim((string) ($payload['given_name'] ?? ''));
            $lastName = trim((string) ($payload['family_name'] ?? ''));
            if ($firstName === '' && $fullName !== '') {
                $parts = preg_split('/\s+/', $fullName, 2);
                $firstName = $parts[0] ?? 'Cribs';
                $lastName = $lastName !== '' ? $lastName : ($parts[1] ?? '');
            }
            if ($firstName === '') {
                $firstName = explode('@', $email)[0] ?: 'User';
            }

            $isNewUser = false;

            $user = DB::transaction(function () use (
                $googleId,
                $email,
                $firstName,
                $lastName,
                &$isNewUser
            ) {
                $existing = User::where('google_id', $googleId)
                    ->orWhere('email', $email)
                    ->first();

                if ($existing) {
                    $existing->forceFill([
                        'google_id' => $existing->google_id ?: $googleId,
                        'auth_provider' => $existing->auth_provider ?: 'google',
                        'email_verified' => 1,
                        'email_verified_at' => $existing->email_verified_at ?? now(),
                        'login_status' => 1,
                        'last_login' => now(),
                    ])->save();
                    return $existing;
                }

                $isNewUser = true;
                do {
                    $userId = (int) str_pad((string) random_int(100000, 999999), 6, '0', STR_PAD_LEFT);
                } while (User::where('user_id', $userId)->exists());

                $created = User::create([
                    'user_id' => $userId,
                    'first_name' => $firstName,
                    'last_name' => $lastName,
                    'email' => $email,
                    'google_id' => $googleId,
                    'auth_provider' => 'google',
                    'phone' => '',
                    'password' => Hash::make(Str::random(48)),
                    'email_verified' => 1,
                    'email_verified_at' => now(),
                    'login_status' => 1,
                    'last_login' => now(),
                ]);

                NotificationSetting::firstOrCreate(
                    [
                        'user_id' => $created->id,
                        'user_type' => 'user',
                    ],
                    [
                        'push_notifications_enabled' => true,
                        'new_messages_enabled' => true,
                        'new_listings_enabled' => true,
                        'price_changes_enabled' => false,
                        'app_updates_enabled' => true,
                    ]
                );

                return $created;
            });

            if ($request->filled('fcm_token')) {
                DeviceToken::updateOrCreate(
                    [
                        'tokenable_id' => $user->id,
                        'tokenable_type' => 'user',
                        'fcm_token' => $request->fcm_token,
                    ],
                    [
                        'platform' => $request->platform,
                        'last_seen_at' => now(),
                    ]
                );
            }

            if ($isNewUser) {
                try {
                    ChatSyncHelper::syncProfile(
                        "user_{$user->user_id}",
                        trim("{$user->first_name} {$user->last_name}"),
                        $user->profile_picture_url
                    );
                } catch (\Throwable $e) {
                    Log::warning('ChatSyncHelper failed after Google signup: ' . $e->getMessage());
                }
            }

            $token = $user->createToken('cribs-arena-google-auth')->plainTextToken;
            $needsOnboarding = empty(trim((string) $user->phone)) ||
                empty(trim((string) $user->area)) ||
                empty(trim((string) $user->agreed_to_terms_version));

            if ($isNewUser && !$needsOnboarding) {
                WelcomeEmailService::sendUserWelcomeIfNeeded($user);
            }

            return response()->json([
                'status' => 'success',
                'token' => $token,
                'user' => $user->fresh(),
                'is_new_user' => $isNewUser,
                'needs_onboarding' => $needsOnboarding,
            ], $isNewUser ? 201 : 200);
        } catch (ValidationException $e) {
            return response()->json(['errors' => $e->errors()], 422);
        } catch (\Throwable $e) {
            Log::error('Google Auth Error: ' . $e->getMessage());
            return response()->json([
                'status' => 'error',
                'error' => 'Google sign-in failed on server. Please try again.',
            ], 500);
        }
    }

    /**
     * Cryptographically verify Google ID token audience & issuer via Google API client.
     */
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
            Log::warning('Google verifyIdToken rejected token: ' . $e->getMessage());
            return null;
        }
    }
}
