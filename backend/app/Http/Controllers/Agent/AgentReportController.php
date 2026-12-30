<?php

namespace App\Http\Controllers\Agent;

use App\Http\Controllers\Controller;
use App\Models\ClientReport;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\ValidationException;

class AgentReportController extends Controller
{
    /**
     * Store a report submitted by an authenticated agent regarding a client/user interaction.
     */
    public function store(Request $request)
    {
        try {
            $agent = Auth::guard('agent')->user();
            if (!$agent) {
                return response()->json(['message' => 'Unauthorized'], 401);
            }

            $validated = $request->validate([
                'reported_user_id' => 'nullable|integer',
                'issue' => 'required|string|max:255',
                'details' => 'nullable|string|max:2000',
            ]);

            $report = ClientReport::create([
                'agent_id' => (string) $agent->agent_id,
                'reported_user_id' => $validated['reported_user_id'] ?? null,
                'issue' => trim($validated['issue']),
                'details' => isset($validated['details']) ? trim($validated['details']) : null,
                'status' => 'pending',
            ]);

            return response()->json([
                'success' => true,
                'message' => 'Report submitted successfully. Our safety team will review it shortly.',
                'data' => $report,
            ], 201);
        } catch (ValidationException $e) {
            return response()->json([
                'success' => false,
                'message' => 'Please select a valid issue before submitting.',
                'errors' => $e->errors(),
            ], 422);
        } catch (\Throwable $e) {
            Log::error('Agent report submission failed: ' . $e->getMessage());
            return response()->json([
                'success' => false,
                'message' => 'Failed to submit report. Please try again later.',
            ], 500);
        }
    }
}
