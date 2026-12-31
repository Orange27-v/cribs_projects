<?php

namespace App\Http\Controllers\User;

use App\Http\Controllers\Controller;
use App\Models\DeviceToken;
use Illuminate\Http\Request;

class LogoutController extends Controller
{
    /**
     * Handle a user logout request.
     *
     * @param  \Illuminate\Http\Request  $request
     * @return \Illuminate\Http\JsonResponse
     */
    public function __invoke(Request $request)
    {
        try {
            $user = $request->user();

            if ($user) {
                $user->currentAccessToken()?->delete();

                DeviceToken::removeForEntity(
                    (int) $user->id,
                    'user',
                    $request->input('fcm_token')
                );

                // Update the user's login status in the database
                $user->forceFill([
                    'login_status' => 0,
                    'last_logout' => now(),
                ])->save();
            }

            return response()->json(['message' => 'Successfully logged out'], 200);

        } catch (\Exception $e) {
            \Illuminate\Support\Facades\Log::error('Logout Error: '.$e->getMessage());
            return response()->json(['error'=> 'An unexpected error occurred during logout.'], 500);
        }
    }
}
