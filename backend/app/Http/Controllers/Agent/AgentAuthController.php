<?php

namespace App\Http\Controllers\Agent;

use App\Http\Controllers\Controller;
use App\Services\WelcomeEmailService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;

class AgentAuthController extends Controller
{
    public function profile(Request $request)
    {
        try {
            $agent = $request->user();

            if (!$agent) {
                return response()->json([
                    'success' => false,
                    'message' => 'Unauthorized'
                ], 401);
            }

            // Load agent information relationship
            $agent->load('information');

            $agentData = $agent->toArray();

            // Add profile_picture_url from information table if exists
            if ($agent->information) {
                $agentData['profile_picture_url'] = $agent->information->profile_picture_url;
            }

            return response()->json([
                'success' => true,
                'data' => $agentData
            ], 200);
        } catch (\Exception $e) {
            Log::error('Failed to fetch agent details: ' . $e->getMessage());
            return response()->json([
                'success' => false,
                'message' => 'An error occurred while retrieving your profile. Please try again later.'
            ], 500);
        }
    }

    public function updateProfile(Request $request)
    {
        try {
            $agent = $request->user();

            if (!$agent) {
                return response()->json(['success' => false, 'message' => 'Unauthorized'], 401);
            }

            $request->validate([
                'first_name' => 'required|string|max:255',
                'last_name' => 'required|string|max:255',
                'phone' => 'required|string|max:20',
                'area' => 'required|string|max:255',
            ]);

            $agent->first_name = $request->first_name;
            $agent->last_name = $request->last_name;
            $agent->phone = $request->phone;
            $agent->area = $request->area;
            $agent->save();

            return response()->json([
                'success' => true,
                'message' => 'Profile updated successfully',
                'data' => $agent
            ], 200);
        } catch (\Exception $e) {
            Log::error('Failed to update agent profile: ' . $e->getMessage());
            return response()->json([
                'success' => false,
                'message' => 'An error occurred while updating your profile. Please try again later.'
            ], 500);
        }
    }

    /**
     * Save manual phone, area/address, role, GPS coordinates, and terms acceptance after Google auth.
     */
    public function completeOnboarding(Request $request)
    {
        $validated = $request->validate([
            'phone' => 'required|string|max:30',
            'area' => 'required|string|max:255',
            'role' => 'required|string|max:100',
            'latitude' => 'nullable|numeric|between:-90,90',
            'longitude' => 'nullable|numeric|between:-180,180',
            'terms_version' => 'required|string|max:20',
        ]);

        $agent = $request->user();
        if (!$agent) {
            return response()->json(['success' => false, 'message' => 'Unauthorized'], 401);
        }

        $agent->phone = trim($validated['phone']);
        $agent->area = trim($validated['area']);
        $agent->role = trim($validated['role']);
        if (isset($validated['latitude'])) {
            $agent->latitude = $validated['latitude'];
        }
        if (isset($validated['longitude'])) {
            $agent->longitude = $validated['longitude'];
        }
        $agent->agreed_to_terms_version = trim($validated['terms_version']);
        $agent->save();

        try {
            \App\Helpers\ChatSyncHelper::syncProfile(
                "agent_{$agent->agent_id}",
                trim("{$agent->first_name} {$agent->last_name}"),
                $agent->information?->profile_picture_url
            );
        } catch (\Throwable $e) {
            Log::warning('Agent ChatSyncHelper failed on completeOnboarding: ' . $e->getMessage());
        }

        WelcomeEmailService::sendAgentWelcomeIfNeeded($agent);

        $agent->load('information');
        $agentData = $agent->toArray();
        if ($agent->information) {
            $agentData['profile_picture_url'] = $agent->information->profile_picture_url;
        }

        return response()->json([
            'success' => true,
            'message' => 'Agent setup completed.',
            'user' => $agentData,
            'needs_onboarding' => false,
        ]);
    }

    /**
     * Update agent latitude and longitude
     */
    public function updateLocation(Request $request)
    {
        try {
            $agent = $request->user();

            if (!$agent) {
                return response()->json(['success' => false, 'message' => 'Unauthorized'], 401);
            }

            $request->validate([
                'latitude' => 'required|numeric|min:-90|max:90',
                'longitude' => 'required|numeric|min:-180|max:180',
            ]);

            $agent->latitude = $request->latitude;
            $agent->longitude = $request->longitude;
            $agent->save();

            return response()->json([
                'success' => true,
                'message' => 'Location updated successfully',
                'data' => [
                    'latitude' => $agent->latitude,
                    'longitude' => $agent->longitude
                ]
            ], 200);
        } catch (\Exception $e) {
            Log::error('Failed to update agent location: ' . $e->getMessage());
            return response()->json([
                'success' => false,
                'message' => 'An error occurred while updating your location. Please try again later.'
            ], 500);
        }
    }
}
