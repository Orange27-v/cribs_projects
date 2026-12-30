<?php

namespace App\Http\Controllers\Agent;

use App\Http\Controllers\Controller;
use App\Models\ClientReport;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Schema;
use Illuminate\Validation\ValidationException;

class AgentReportController extends Controller
{
    /**
     * List safety reports filed against or submitted by the authenticated agent.
     */
    public function index()
    {
        try {
            $agent = Auth::guard('agent')->user();
            if (!$agent) {
                return response()->json(['message' => 'Unauthorized'], 401);
            }

            $agentId = $agent->agent_id;
            $received = [];
            $submitted = [];

            if (Schema::hasTable('agent_reports')) {
                $received = DB::table('agent_reports')
                    ->where('agent_reports.agent_id', $agentId)
                    ->leftJoin('cribs_users', function ($join) {
                        $join->on('agent_reports.user_id', '=', 'cribs_users.user_id')
                            ->orOn('agent_reports.user_id', '=', 'cribs_users.id');
                    })
                    ->select(
                        'agent_reports.id',
                        'agent_reports.issue',
                        'agent_reports.details',
                        'agent_reports.status',
                        'agent_reports.created_at',
                        'cribs_users.first_name',
                        'cribs_users.last_name',
                        'cribs_users.profile_picture_url'
                    )
                    ->orderBy('agent_reports.created_at', 'desc')
                    ->get()
                    ->map(function ($report) {
                        $name = trim(($report->first_name ?? '') . ' ' . ($report->last_name ?? ''));
                        return [
                            'id' => $report->id,
                            'direction' => 'received',
                            'counterparty_name' => $name !== '' ? $name : 'Client',
                            'counterparty_image' => $report->profile_picture_url,
                            'issue' => $report->issue,
                            'details' => $report->details,
                            'status' => $report->status ?? 'pending',
                            'created_at' => $report->created_at,
                        ];
                    })
                    ->values()
                    ->all();
            }

            if (Schema::hasTable('client_reports')) {
                $submitted = DB::table('client_reports')
                    ->where('client_reports.agent_id', (string) $agentId)
                    ->leftJoin('cribs_users', function ($join) {
                        $join->on('client_reports.reported_user_id', '=', 'cribs_users.user_id')
                            ->orOn('client_reports.reported_user_id', '=', 'cribs_users.id');
                    })
                    ->select(
                        'client_reports.id',
                        'client_reports.issue',
                        'client_reports.details',
                        'client_reports.status',
                        'client_reports.created_at',
                        'cribs_users.first_name',
                        'cribs_users.last_name',
                        'cribs_users.profile_picture_url'
                    )
                    ->orderBy('client_reports.created_at', 'desc')
                    ->get()
                    ->map(function ($report) {
                        $name = trim(($report->first_name ?? '') . ' ' . ($report->last_name ?? ''));
                        return [
                            'id' => $report->id,
                            'direction' => 'submitted',
                            'counterparty_name' => $name !== '' ? $name : 'Reported Client',
                            'counterparty_image' => $report->profile_picture_url,
                            'issue' => $report->issue,
                            'details' => $report->details,
                            'status' => $report->status ?? 'pending',
                            'created_at' => $report->created_at,
                        ];
                    })
                    ->values()
                    ->all();
            }

            return response()->json([
                'success' => true,
                'data' => [
                    'received_reports' => $received,
                    'submitted_reports' => $submitted,
                ],
            ]);
        } catch (\Throwable $e) {
            Log::error('Fetching agent reports failed: ' . $e->getMessage());
            return response()->json([
                'success' => false,
                'message' => 'Failed to load reports. Please try again later.',
            ], 500);
        }
    }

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
