<?php

namespace App\Http\Controllers\User;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Validator;

class PropertyTrackingController extends Controller
{
    /**
     * Increment property view count.
     */
    public function incrementViewCount(Request $request): JsonResponse
    {
        return $this->updateMetric(
            $request,
            function (int $dbId): void {
                DB::table('properties')->where('id', $dbId)->increment('view_count');
            },
            'View count incremented successfully',
            'An error occurred while updating property view count.'
        );
    }

    /**
     * Increment property inspection booking count.
     */
    public function incrementInspectionBookingCount(Request $request): JsonResponse
    {
        return $this->updateMetric(
            $request,
            function (int $dbId): void {
                DB::table('properties')
                    ->where('id', $dbId)
                    ->increment('inspection_booking_count');
            },
            'Inspection booking count incremented successfully',
            'An error occurred while updating property inspection count.'
        );
    }

    /**
     * Increment property leads count.
     */
    public function incrementLeadsCount(Request $request): JsonResponse
    {
        return $this->updateMetric(
            $request,
            function (int $dbId): void {
                DB::table('properties')->where('id', $dbId)->increment('leads_count');
            },
            'Leads count incremented successfully',
            'An error occurred while updating property leads count.'
        );
    }

    /**
     * Decrement property leads count (when property is unsaved).
     */
    public function decrementLeadsCount(Request $request): JsonResponse
    {
        return $this->updateMetric(
            $request,
            function (int $dbId): void {
                DB::table('properties')
                    ->where('id', $dbId)
                    ->where('leads_count', '>', 0)
                    ->decrement('leads_count');
            },
            'Leads count decremented successfully',
            'An error occurred while updating property leads count.'
        );
    }

    /**
     * Get property tracking statistics.
     */
    public function getPropertyStats(Request $request): JsonResponse
    {
        return $this->updateMetric(
            $request,
            null,
            'Property statistics retrieved successfully',
            'An error occurred while retrieving property statistics.'
        );
    }

    /**
     * Resolve by public `property_id` first, falling back to numeric PK `id`
     * so older/newer app builds never fail tracking validation with 422.
     */
    private function resolveProperty(int $identifier): ?object
    {
        return DB::table('properties')
            ->where('property_id', $identifier)
            ->select('id', 'property_id', 'view_count', 'inspection_booking_count', 'leads_count')
            ->first()
            ?? DB::table('properties')
                ->where('id', $identifier)
                ->select('id', 'property_id', 'view_count', 'inspection_booking_count', 'leads_count')
                ->first();
    }

    private function updateMetric(
        Request $request,
        ?callable $mutation,
        string $successMessage,
        string $errorMessage
    ): JsonResponse {
        $validator = Validator::make($request->all(), [
            'property_id' => 'required|integer',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validation failed',
                'errors' => $validator->errors(),
            ], 422);
        }

        try {
            $identifier = (int) $request->input('property_id');
            $property = $this->resolveProperty($identifier);

            if (!$property) {
                return response()->json([
                    'success' => false,
                    'message' => 'Property not found',
                ], 404);
            }

            if ($mutation !== null) {
                $mutation((int) $property->id);
            }

            $fresh = DB::table('properties')
                ->where('id', $property->id)
                ->select('property_id', 'view_count', 'inspection_booking_count', 'leads_count')
                ->first();

            return response()->json([
                'success' => true,
                'message' => $successMessage,
                'data' => [
                    'property_id' => $fresh->property_id,
                    'view_count' => $fresh->view_count,
                    'inspection_booking_count' => $fresh->inspection_booking_count,
                    'leads_count' => $fresh->leads_count,
                ],
            ], 200);
        } catch (\Exception $e) {
            Log::error('Property tracking update failed: ' . $e->getMessage());
            return response()->json([
                'success' => false,
                'message' => $errorMessage,
            ], 500);
        }
    }
}
