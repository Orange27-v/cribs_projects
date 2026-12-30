import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../constants.dart';
import '../models/notification_model.dart';
import 'token_storage_service.dart';

/// Singleton notification manager using piggybacked unread counts and optimistic
/// updates without duplicate 30s timers.
class AgentNotificationService {
  static final AgentNotificationService _instance =
      AgentNotificationService._internal();

  factory AgentNotificationService() => _instance;

  AgentNotificationService._internal();

  final String baseUrl = kAgentBaseUrl;
  final TokenStorageService _tokenStorage = TokenStorageService();

  StreamController<List<NotificationModel>>? _notificationsController;
  StreamController<int>? _unreadCountController;
  Timer? _syncTimer;

  List<NotificationModel> _cachedNotifications = [];
  int _lastUnreadCount = 0;

  void _ensureSyncTimer() {
    _syncTimer?.cancel();
    _syncTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (_notificationsController?.hasListener == true) {
        fetchNotifications();
      } else if (_unreadCountController?.hasListener == true) {
        getUnreadCount();
      } else {
        _cancelSyncIfIdle();
      }
    });
  }

  void _cancelSyncIfIdle() {
    final hasNotificationListeners =
        _notificationsController?.hasListener == true;
    final hasUnreadListeners = _unreadCountController?.hasListener == true;
    if (!hasNotificationListeners && !hasUnreadListeners) {
      _syncTimer?.cancel();
      _syncTimer = null;
    }
  }

  void dispose() {
    _syncTimer?.cancel();
    _syncTimer = null;
    _notificationsController?.close();
    _unreadCountController?.close();
    _notificationsController = null;
    _unreadCountController = null;
  }

  void _emitUnreadCount(dynamic raw) {
    final parsed = int.tryParse(raw?.toString() ?? '');
    if (parsed == null) return;
    _lastUnreadCount = parsed < 0 ? 0 : parsed;
    _unreadCountController?.add(_lastUnreadCount);
  }

  /// Fetch latest unread count directly when notifications list isn't loaded.
  Future<int> getUnreadCount() async {
    try {
      final token = await _tokenStorage.getToken();
      if (token == null) return 0;

      final response = await http.get(
        Uri.parse('$baseUrl/notifications/unread-count'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] != null) {
          _emitUnreadCount(data['data']['unread_count']);
          return _lastUnreadCount;
        }
      }
      return _lastUnreadCount;
    } catch (e) {
      debugPrint('Error fetching unread count: $e');
      return _lastUnreadCount;
    }
  }

  Stream<int> getUnreadNotificationsCountStream() {
    if (_unreadCountController == null || _unreadCountController!.isClosed) {
      _unreadCountController = StreamController<int>.broadcast(
        onListen: () {
          _unreadCountController?.add(_lastUnreadCount);
          getUnreadCount();
          _ensureSyncTimer();
        },
        onCancel: _cancelSyncIfIdle,
      );
    } else {
      getUnreadCount();
    }
    return _unreadCountController!.stream;
  }

  /// Fetch paginated notifications and sync piggybacked unread count immediately.
  Future<List<NotificationModel>> fetchNotifications({
    int page = 1,
    int perPage = 40,
    bool unreadOnly = false,
  }) async {
    try {
      final token = await _tokenStorage.getToken();
      if (token == null) return [];

      final query = unreadOnly ? '&unread_only=true' : '';
      final response = await http.get(
        Uri.parse(
          '$baseUrl/notifications?page=$page&per_page=$perPage$query',
        ),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final Map<String, dynamic> result = jsonDecode(response.body);
        if (result['unread_count'] != null) {
          _emitUnreadCount(result['unread_count']);
        }
        if (result['success'] == true && result['data'] != null) {
          final data = result['data'];
          List<dynamic> list = [];
          if (data is Map && data['data'] != null) {
            list = data['data'] as List<dynamic>;
          } else if (data is List) {
            list = data;
          }

          final notifications =
              list.map((json) => NotificationModel.fromJson(json)).toList();
          if (page == 1 && !unreadOnly) {
            _cachedNotifications = notifications;
          }
          _notificationsController?.add(notifications);
          return notifications;
        }
      }
      return _cachedNotifications;
    } catch (e) {
      debugPrint('Error fetching notifications: $e');
      return _cachedNotifications;
    }
  }

  Stream<List<NotificationModel>> getNotificationsStream() {
    if (_notificationsController == null || _notificationsController!.isClosed) {
      _notificationsController =
          StreamController<List<NotificationModel>>.broadcast(
        onListen: () {
          if (_cachedNotifications.isNotEmpty) {
            _notificationsController?.add(_cachedNotifications);
          }
          fetchNotifications();
          _ensureSyncTimer();
        },
        onCancel: _cancelSyncIfIdle,
      );
    } else {
      fetchNotifications();
    }
    return _notificationsController!.stream;
  }

  /// Optimistically mark one notification as read and sync backend state.
  Future<bool> markAsRead(String notificationId) async {
    _cachedNotifications = _cachedNotifications
        .map((n) => n.id == notificationId
            ? NotificationModel(
                id: n.id,
                receiverId: n.receiverId,
                receiverType: n.receiverType,
                type: n.type,
                title: n.title,
                body: n.body,
                data: n.data,
                isRead: true,
                createdAt: n.createdAt,
                updatedAt: DateTime.now(),
              )
            : n)
        .toList();
    _notificationsController?.add(_cachedNotifications);
    if (_lastUnreadCount > 0) {
      _lastUnreadCount--;
      _unreadCountController?.add(_lastUnreadCount);
    }

    try {
      final token = await _tokenStorage.getToken();
      if (token == null) return false;

      final response = await http.post(
        Uri.parse('$baseUrl/notifications/$notificationId/read'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['unread_count'] != null) {
          _emitUnreadCount(data['unread_count']);
        }
        return data['success'] == true;
      }
      return false;
    } catch (e) {
      debugPrint('Error marking notification as read: $e');
      getUnreadCount();
      return false;
    }
  }

  /// Optimistically mark all notifications read and update piggybacked counter.
  Future<bool> markAllAsRead() async {
    _lastUnreadCount = 0;
    _unreadCountController?.add(0);
    _cachedNotifications = _cachedNotifications
        .map((n) => n.isRead
            ? n
            : NotificationModel(
                id: n.id,
                receiverId: n.receiverId,
                receiverType: n.receiverType,
                type: n.type,
                title: n.title,
                body: n.body,
                data: n.data,
                isRead: true,
                createdAt: n.createdAt,
                updatedAt: DateTime.now(),
              ))
        .toList();
    _notificationsController?.add(_cachedNotifications);

    try {
      final token = await _tokenStorage.getToken();
      if (token == null) return false;

      final response = await http.post(
        Uri.parse('$baseUrl/notifications/mark-all-read'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['unread_count'] != null) {
          _emitUnreadCount(data['unread_count']);
        }
        return data['success'] == true;
      }
      return false;
    } catch (e) {
      debugPrint('Error marking all notifications as read: $e');
      getUnreadCount();
      return false;
    }
  }
}
