<?php

namespace App\Http\Controllers;

use App\Jobs\SendChatNotificationJob;
use App\Models\DeviceToken;
use App\Models\Notification;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\Rule;

class NotificationController extends Controller
{
    public function index(Request $request)
    {
        try {
            $user = Auth::user();
            $agent = Auth::guard('agent')->user();

            if (!$user && !$agent) {
                return response()->json(['message' => 'Unauthenticated.'], 401);
            }

            $receiverId = $user ? $user->id : $agent->id;
            $receiverType = $user ? 'user' : 'agent';
            $perPage = max(1, min((int) $request->query('per_page', 20), 50));

            $baseQuery = Notification::where('receiver_id', $receiverId)
                ->where('receiver_type', $receiverType);

            $unreadCount = (clone $baseQuery)
                ->where('is_read', false)
                ->count();

            $listQuery = (clone $baseQuery)->select([
                'id',
                'receiver_id',
                'receiver_type',
                'type',
                'title',
                'body',
                'data',
                'is_read',
                'created_at',
                'updated_at',
            ]);

            if ($request->boolean('unread_only')) {
                $listQuery->where('is_read', false);
            }

            $notifications = $listQuery
                ->orderByDesc('created_at')
                ->orderByDesc('id')
                ->paginate($perPage);

            return response()->json(array_merge(
                $notifications->toArray(),
                ['unread_count' => $unreadCount]
            ));
        } catch (\Exception $e) {
            Log::error('Failed to fetch notifications: ' . $e->getMessage());
            return response()->json([
                'success' => false,
                'message' => 'An error occurred while loading your notifications. Please try again later.'
            ], 500);
        }
    }

    public function markAsRead(Request $request, $id)
    {
        try {
            $user = Auth::user();
            $agent = Auth::guard('agent')->user();

            if (!$user && !$agent) {
                return response()->json(['message' => 'Unauthenticated.'], 401);
            }

            $receiverId = $user ? $user->id : $agent->id;
            $receiverType = $user ? 'user' : 'agent';

            $notification = Notification::where('id', $id)
                ->where('receiver_id', $receiverId)
                ->where('receiver_type', $receiverType)
                ->first();

            if (!$notification) {
                return response()->json(['message' => 'Notification not found or unauthorized.'], 404);
            }

            if (!$notification->is_read) {
                $notification->is_read = true;
                $notification->save();
            }

            $unreadCount = Notification::where('receiver_id', $receiverId)
                ->where('receiver_type', $receiverType)
                ->where('is_read', false)
                ->count();

            return response()->json([
                'message' => 'Notification marked as read.',
                'unread_count' => $unreadCount,
            ]);
        } catch (\Exception $e) {
            Log::error('Failed to mark notification as read: ' . $e->getMessage());
            return response()->json([
                'success' => false,
                'message' => 'An error occurred while updating your notification. Please try again later.'
            ], 500);
        }
    }

    public function markAllAsRead(Request $request)
    {
        try {
            $user = Auth::user();
            $agent = Auth::guard('agent')->user();

            if (!$user && !$agent) {
                return response()->json(['message' => 'Unauthenticated.'], 401);
            }

            $receiverId = $user ? $user->id : $agent->id;
            $receiverType = $user ? 'user' : 'agent';

            Notification::where('receiver_id', $receiverId)
                ->where('receiver_type', $receiverType)
                ->where('is_read', false)
                ->update([
                    'is_read' => true,
                    'updated_at' => now(),
                ]);

            return response()->json([
                'message' => 'All notifications marked as read.',
                'unread_count' => 0,
            ]);
        } catch (\Exception $e) {
            Log::error('Failed to mark all notifications as read: ' . $e->getMessage());
            return response()->json([
                'success' => false,
                'message' => 'An error occurred while updating your notifications. Please try again later.'
            ], 500);
        }
    }

    public function storeDeviceToken(Request $request)
    {
        try {
            $authEntity = Auth::user();

            if (!$authEntity) {
                $authEntity = Auth::guard('agent')->user();
            }

            if (!$authEntity) {
                Log::warning('📲 Device token storage failed: Unauthenticated.');
                return response()->json(['message' => 'Unauthenticated.'], 401);
            }

            $tokenableId = $authEntity->id;
            $tokenableType = ($authEntity instanceof \App\Models\Agent) ? 'agent' : 'user';

            $request->validate([
                'fcm_token' => 'required|string',
                'platform' => ['nullable', 'string', Rule::in(['android', 'ios'])],
            ]);

            DeviceToken::syncForEntity(
                (int) $tokenableId,
                $tokenableType,
                $request->fcm_token,
                $request->platform
            );

            return response()->json(['message' => 'Device token stored successfully.']);
        } catch (\Exception $e) {
            Log::error('Failed to store device token: ' . $e->getMessage());
            return response()->json([
                'success' => false,
                'message' => 'An error occurred while saving your notification identity. Please try again later.'
            ], 500);
        }
    }

    public function removeDeviceToken(Request $request)
    {
        try {
            $authEntity = Auth::user() ?? Auth::guard('agent')->user();
            if (!$authEntity) {
                return response()->json(['message' => 'Unauthenticated.'], 401);
            }

            $request->validate([
                'fcm_token' => 'nullable|string',
            ]);

            $tokenableType = ($authEntity instanceof \App\Models\Agent) ? 'agent' : 'user';
            DeviceToken::removeForEntity(
                (int) $authEntity->id,
                $tokenableType,
                $request->input('fcm_token')
            );

            return response()->json(['message' => 'Device token removed successfully.']);
        } catch (\Exception $e) {
            Log::error('Failed to remove device token: ' . $e->getMessage());
            return response()->json([
                'success' => false,
                'message' => 'Could not clear notification token.'
            ], 500);
        }
    }

    public function handleChatWebhook(Request $request)
    {
        try {
            $apiKey = $request->header('X-API-KEY');
            $expectedKey = config('services.laravel.api_key');
            if (empty($expectedKey) || !is_string($apiKey) || !hash_equals((string) $expectedKey, $apiKey)) {
                Log::warning('Unauthorized chat webhook access attempt.', ['ip' => $request->ip()]);
                return response()->json(['message' => 'Unauthorized.'], 401);
            }

            $validated = $request->validate([
                'message_uuid' => 'required|string|unique:notifications,data->message_uuid',
                'conversationId' => 'required|string',
                'senderId' => 'required|integer',
                'receiverId' => 'required|integer',
                'messageContent' => 'required|string',
                'timestamp' => 'required|date',
            ]);

            SendChatNotificationJob::dispatchAfterResponse(
                $validated['message_uuid'],
                $validated['conversationId'],
                $validated['senderId'],
                $validated['receiverId'],
                $validated['messageContent'],
                $validated['timestamp']
            );

            return response()->json(['message' => 'Chat notification webhook received and job dispatched.']);
        } catch (\Exception $e) {
            Log::error('Chat webhook error: ' . $e->getMessage());
            return response()->json([
                'success' => false,
                'message' => 'An error occurred while processing the notification.'
            ], 500);
        }
    }
}
