<?php

namespace App\Http\Controllers\Verification;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use App\Models\Verification;
use Illuminate\Support\Str;
use Illuminate\Support\Facades\Auth;
use App\Services\VerificationService; // Import the service
use App\Jobs\ProcessNinVerification; // Import the job
use Illuminate\Support\Facades\Log;

class NinController extends Controller
{
    protected $verificationService;

    public function __construct(VerificationService $verificationService)
    {
        $this->verificationService = $verificationService;
    }

    public function verify(Request $request)
    {
        $validatedData = $request->validate([
            'nin' => 'required|string|digits:11',
            'firstname' => 'required|string',
            'lastname' => 'required|string',
            'dob' => 'nullable|date_format:Y-m-d',
            'phone' => 'nullable|string',
            'email' => 'nullable|email',
            'gender' => 'nullable|string|in:Male,Female',
        ]);

        try {
            $user = Auth::user();
            if (!$user) {
                return response()->json(['message' => 'Unauthenticated.'], 401);
            }
            $receiverType = $user instanceof \App\Models\Agent ? 'agent' : 'user';

            // Idempotency: return existing pending/verified verification instead of double-billing
            $existing = Verification::where('receiver_id', $user->id)
                ->where('receiver_type', $receiverType)
                ->where('type', 'nin')
                ->whereIn('status', ['pending', 'verified'])
                ->latest()
                ->first();

            if ($existing) {
                return response()->json([
                    'verification_id' => $existing->verification_id,
                    'status' => $existing->status,
                    'message' => $existing->status === 'verified'
                        ? 'NIN is already verified.'
                        : 'NIN verification is already in progress.',
                ]);
            }

            $verification = Verification::create([
                'receiver_id' => $user->id,
                'receiver_type' => $receiverType,
                'type' => 'nin',
                'value' => $request->nin,
                'status' => 'pending',
                'verification_id' => (string) Str::uuid(),
                'qoreid_reference' => null,
                'response_payload' => null,
            ]);

            // Dispatch the job to process the verification in the background
            ProcessNinVerification::dispatch($verification, $validatedData);

            return response()->json([
                'verification_id' => $verification->verification_id,
                'status' => 'pending',
                'message' => 'NIN verification has been initiated.',
            ]);
        } catch (\Exception $e) {
            Log::error('NIN verification failed to initiate: ' . $e->getMessage());
            return response()->json([
                'status' => 'error',
                'message' => 'An error occurred while initiating NIN verification. Please try again later.'
            ], 500);
        }
    }
}
