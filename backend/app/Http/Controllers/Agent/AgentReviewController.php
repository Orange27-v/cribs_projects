<?php

namespace App\Http\Controllers\Agent;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Schema;

class AgentReviewController extends Controller
{
    /**
     * Get all reviews and safety reports associated with the authenticated agent.
     */
    public function getMyReviews(Request $request)
    {
        $agent = $request->user();
        $agentId = $agent->agent_id;

        try {
            $reviews = DB::table('agent_reviews')
                ->where('agent_reviews.agent_id', $agentId)
                ->leftJoin('cribs_users', 'agent_reviews.user_id', '=', 'cribs_users.user_id')
                ->select(
                    'agent_reviews.id',
                    'agent_reviews.rating',
                    'agent_reviews.review_text',
                    'agent_reviews.created_at',
                    'cribs_users.first_name',
                    'cribs_users.last_name',
                    'cribs_users.profile_picture_url'
                )
                ->orderBy('agent_reviews.created_at', 'desc')
                ->get();

            $ratingBreakdown = DB::table('agent_reviews')
                ->where('agent_id', $agentId)
                ->whereNotNull('rating')
                ->selectRaw('rating, COUNT(*) as count')
                ->groupBy('rating')
                ->pluck('count', 'rating')
                ->toArray();

            $agentInfo = DB::table('agent_information')
                ->where('agent_id', $agentId)
                ->select('average_rating', 'total_reviews', 'profile_picture_url')
                ->first();

            $agentProfile = DB::table('cribs_agents')
                ->where('agent_id', $agentId)
                ->select('first_name', 'last_name', 'area')
                ->first();

            $receivedReports = $this->fetchReceivedReports($agentId);
            $submittedReports = $this->fetchSubmittedReports($agentId);

            $computedTotal = $reviews->count();
            $totalReviews = $agentInfo && ($agentInfo->total_reviews ?? 0) > 0
                ? (int) $agentInfo->total_reviews
                : $computedTotal;

            return response()->json([
                'status' => 'success',
                'data' => [
                    'reviews' => $reviews->map(function ($review) {
                        $fullName = trim(($review->first_name ?? '') . ' ' . ($review->last_name ?? ''));
                        return [
                            'id' => $review->id,
                            'reviewer_name' => $fullName !== '' ? $fullName : 'Cribs Client',
                            'reviewer_image' => $review->profile_picture_url,
                            'review_text' => $review->review_text,
                            'rating' => (int) ($review->rating ?? 0),
                            'created_at' => $review->created_at,
                        ];
                    })->values(),
                    'received_reports' => $receivedReports,
                    'submitted_reports' => $submittedReports,
                    'total_reports' => count($receivedReports) + count($submittedReports),
                    'rating_breakdown' => [
                        '5' => (int) ($ratingBreakdown[5] ?? 0),
                        '4' => (int) ($ratingBreakdown[4] ?? 0),
                        '3' => (int) ($ratingBreakdown[3] ?? 0),
                        '2' => (int) ($ratingBreakdown[2] ?? 0),
                        '1' => (int) ($ratingBreakdown[1] ?? 0),
                    ],
                    'average_rating' => $agentInfo ? (string) ($agentInfo->average_rating ?? '0.0') : '0.0',
                    'total_reviews' => $totalReviews,
                    'agent_name' => $agentProfile ? trim(($agentProfile->first_name ?? '') . ' ' . ($agentProfile->last_name ?? '')) : '',
                    'agent_image' => $agentInfo ? $agentInfo->profile_picture_url : null,
                    'agent_location' => $agentProfile ? ($agentProfile->area ?? '') : '',
                ],
            ]);
        } catch (\Exception $e) {
            Log::error('Failed to fetch reviews: ' . $e->getMessage());
            return response()->json([
                'status' => 'error',
                'message' => 'An error occurred while loading your reviews. Please try again later.',
            ], 500);
        }
    }

    /**
     * Fetch client reports filed against this agent (`agent_reports`).
     */
    private function fetchReceivedReports($agentId): array
    {
        if (!Schema::hasTable('agent_reports')) {
            return [];
        }

        $rows = DB::table('agent_reports')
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
            ->get();

        return $rows->map(function ($report) {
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
        })->values()->all();
    }

    /**
     * Fetch safety reports submitted by this agent (`client_reports`).
     */
    private function fetchSubmittedReports($agentId): array
    {
        if (!Schema::hasTable('client_reports')) {
            return [];
        }

        $rows = DB::table('client_reports')
            ->where('client_reports.agent_id', (string) $agentId)
            ->leftJoin('cribs_users', function ($join) {
                $join->on('client_reports.reported_user_id', '=', 'cribs_users.user_id')
                    ->orOn('client_reports.reported_user_id', '=', 'cribs_users.id');
            })
            ->select(
                'client_reports.id',
                'client_reports.reported_user_id',
                'client_reports.issue',
                'client_reports.details',
                'client_reports.status',
                'client_reports.created_at',
                'cribs_users.first_name',
                'cribs_users.last_name',
                'cribs_users.profile_picture_url'
            )
            ->orderBy('client_reports.created_at', 'desc')
            ->get();

        return $rows->map(function ($report) {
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
        })->values()->all();
    }
}
