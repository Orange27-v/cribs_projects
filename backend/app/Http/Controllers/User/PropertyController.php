<?php

namespace App\Http\Controllers\User;

use Illuminate\Http\Request;
use App\Models\Property;
use App\Models\Agent;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;
use Illuminate\Support\Facades\Log;
use App\Http\Controllers\Controller;

class PropertyController extends Controller
{
    /**
     * List all properties with pagination
     * Optional query parameter: ?per_page=20
     */
    public function index(Request $request)
    {
        try {
            $perPage = max(1, min((int) $request->query('per_page', 20), 50));

            $query = Property::with(['agent.information']);

            if ($search = trim((string) $request->query('search', ''))) {
                $query->where(function ($q) use ($search) {
                    $like = '%' . $search . '%';
                    $q->where('title', 'like', $like)
                        ->orWhere('location', 'like', $like)
                        ->orWhere('address', 'like', $like)
                        ->orWhere('type', 'like', $like)
                        ->orWhere('description', 'like', $like);
                });
            }

            if ($listingType = $request->query('listing_type')) {
                $query->where('listing_type', $listingType);
            }

            if ($type = $request->query('type')) {
                $query->where('type', $type);
            }

            if ($request->filled('beds')) {
                $query->where('beds', '>=', (int) $request->query('beds'));
            }

            if ($request->filled('max_beds')) {
                $query->where('beds', '<=', (int) $request->query('max_beds'));
            }

            if ($request->filled('baths')) {
                $query->where('baths', '>=', (int) $request->query('baths'));
            }

            if ($request->filled('max_baths')) {
                $query->where('baths', '<=', (int) $request->query('max_baths'));
            }

            if ($request->filled('min_price')) {
                $query->where('price', '>=', (float) $request->query('min_price'));
            }

            if ($request->filled('max_price')) {
                $query->where('price', '<=', (float) $request->query('max_price'));
            }

            $properties = $query
                ->orderBy('created_at', 'desc')
                ->paginate($perPage);

            return response()->json([
                'status' => 'success',
                'message' => 'Properties loaded successfully',
                'data' => $properties->items(),
                'pagination' => [
                    'total' => $properties->total(),
                    'per_page' => $properties->perPage(),
                    'current_page' => $properties->currentPage(),
                    'last_page' => $properties->lastPage(),
                ]
            ], 200);
        } catch (\Exception $e) {
            Log::error('Failed to load properties: ' . $e->getMessage());
            return response()->json([
                'status' => 'error',
                'message' => 'An error occurred while loading properties. Please try again later.'
            ], 500);
        }
    }

    /**
     * Lightweight autocomplete suggestions for property search.
     * Query parameters: ?q=lekki&limit=8
     */
    public function suggestions(Request $request)
    {
        try {
            $queryText = trim((string) $request->query('q', ''));
            $limit = max(1, min((int) $request->query('limit', 8), 15));

            $suggestions = [];
            $seen = [];

            $pushSuggestion = function (?string $value, string $category) use (&$suggestions, &$seen, $limit) {
                if (count($suggestions) >= $limit) {
                    return;
                }
                $clean = trim((string) $value);
                if ($clean === '') {
                    return;
                }
                $key = strtolower($clean);
                if (isset($seen[$key])) {
                    return;
                }
                $seen[$key] = true;
                $suggestions[] = [
                    'text' => $clean,
                    'category' => $category,
                ];
            };

            if ($queryText === '') {
                $locations = Property::query()
                    ->whereNotNull('location')
                    ->where('location', '!=', '')
                    ->select('location')
                    ->distinct()
                    ->limit($limit)
                    ->pluck('location');

                foreach ($locations as $loc) {
                    $pushSuggestion($loc, 'area');
                }

                $types = Property::query()
                    ->whereNotNull('type')
                    ->where('type', '!=', '')
                    ->select('type')
                    ->distinct()
                    ->limit(5)
                    ->pluck('type');

                foreach ($types as $t) {
                    $pushSuggestion($t, 'type');
                }
            } else {
                $like = '%' . $queryText . '%';

                $locations = Property::query()
                    ->where('location', 'like', $like)
                    ->select('location')
                    ->distinct()
                    ->limit($limit)
                    ->pluck('location');

                foreach ($locations as $loc) {
                    $pushSuggestion($loc, 'area');
                }

                $types = Property::query()
                    ->where('type', 'like', $like)
                    ->select('type')
                    ->distinct()
                    ->limit(4)
                    ->pluck('type');

                foreach ($types as $t) {
                    $pushSuggestion($t, 'type');
                }

                if (count($suggestions) < $limit) {
                    $titles = Property::query()
                        ->where('title', 'like', $like)
                        ->select('title')
                        ->distinct()
                        ->limit($limit - count($suggestions))
                        ->pluck('title');

                    foreach ($titles as $title) {
                        $pushSuggestion($title, 'listing');
                    }
                }
            }

            return response()->json([
                'status' => 'success',
                'data' => $suggestions,
            ], 200);
        } catch (\Exception $e) {
            Log::error('Failed to fetch property suggestions: ' . $e->getMessage());
            return response()->json([
                'status' => 'error',
                'data' => [],
                'message' => 'Failed to fetch suggestions.',
            ], 500);
        }
    }

    /**
     * Display the specified property.
     */
    public function show($propertyId)
    {
        try {
            $property = Property::with(['agent.information'])
                ->where(function ($query) use ($propertyId) {
                    $query->where('id', $propertyId)
                        ->orWhere('property_id', $propertyId);
                })
                ->firstOrFail();

            return response()->json([
                'status' => 'success',
                'message' => 'Property loaded successfully',
                'data' => $property
            ], 200);
        } catch (\Illuminate\Database\Eloquent\ModelNotFoundException $e) {
            return response()->json([
                'status' => 'error',
                'message' => 'Property not found'
            ], 404);
        } catch (\Exception $e) {
            Log::error('Failed to load property: ' . $e->getMessage());
            return response()->json([
                'status' => 'error',
                'message' => 'An error occurred while loading property details. Please try again later.'
            ], 500);
        }
    }

    /**
     * Get properties by a specific agent ID with pagination
     */
    public function getPropertiesByAgent(Request $request, $agentId)
    {
        try {
            $perPage = (int) $request->query('per_page', 20);

            // OPTIMIZATION: Add eager loading with column selection
            $properties = Property::where('agent_id', $agentId)
                ->where('status', 'Active')
                ->orderByDesc('created_at')
                ->with(['agent.information'])
                ->paginate($perPage);

            return response()->json([
                'status' => 'success',
                'message' => 'Properties loaded successfully for agent',
                'data' => $properties->items(),
                'pagination' => [
                    'total' => $properties->total(),
                    'per_page' => $properties->perPage(),
                    'current_page' => $properties->currentPage(),
                    'last_page' => $properties->lastPage(),
                ]
            ], 200);
        } catch (\Exception $e) {
            Log::error('Failed to fetch properties for agent: ' . $e->getMessage());
            return response()->json([
                'status' => 'error',
                'message' => 'An error occurred while fetching properties for this agent. Please try again later.'
            ], 500);
        }
    }

    /**
     * Get new properties by a specific agent ID
     * FIX: Added pagination support for consistency
     */
    public function getNewPropertiesByAgent(Request $request, $agentId)
    {
        try {
            // ADDED: Pagination support
            $limit = (int) $request->query('limit', 10);

            // OPTIMIZATION: Add eager loading with column selection
            $properties = Property::where('agent_id', $agentId)
                ->where('status', 'Active')
                ->orderByDesc('created_at')
                ->with(['agent.information'])
                ->limit($limit)
                ->get();

            return response()->json([
                'status' => 'success',
                'message' => 'New properties fetched successfully',
                'data' => $properties
            ], 200);
        } catch (\Exception $e) {
            Log::error('Failed to fetch new properties: ' . $e->getMessage());
            return response()->json([
                'status' => 'error',
                'message' => 'An error occurred while fetching newest properties. Please try again later.'
            ], 500);
        }
    }
}
