import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cribs_arena/constants.dart';
import 'package:cribs_arena/exceptions/network_exception.dart';
import 'package:cribs_arena/models/notification_model.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class NetworkConfig {
  static const Duration requestTimeout = Duration(seconds: 10);
  static const int maxRetries = 2;
  static const Duration retryDelay = Duration(seconds: 1);
}

class Result<T> {
  final T? data;
  final NetworkException? error;

  bool get isSuccess => error == null;
  bool get isError => error != null;

  Result.success(this.data) : error = null;
  Result.failure(this.error) : data = null;
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal({http.Client? client})
      : _client = client ?? http.Client();

  /// Dedicated instance constructor for isolated widget/unit testing.
  @visibleForTesting
  factory NotificationService.withClient(http.Client client) =>
      NotificationService._internal(client: client);

  static final String _baseUrl = kBaseUrl;
  final http.Client _client;

  StreamController<List<NotificationModel>>? _notificationsController;
  Timer? _pollingTimer;
  String? _token;
  List<NotificationModel> _cachedNotifications = [];
  int _cachedUnreadCount = 0;
  int _currentPage = 1;
  int _lastPage = 1;
  bool _isLoadingMore = false;
  bool _isFetchingList = false;
  bool _isFetchingUnread = false;

  bool get hasMore => _currentPage < _lastPage;
  bool get isLoadingMore => _isLoadingMore;

  StreamController<int>? _unreadCountController;
  Timer? _unreadCountPollingTimer;

  void setAuthToken(String token) {
    _token = token;
  }

  Map<String, String> _buildHeaders(String token) => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      };

  Future<http.Response> _safeRequest({
    required Future<http.Response> Function() request,
    int retryCount = 0,
  }) async {
    try {
      final response = await request().timeout(NetworkConfig.requestTimeout);
      _validateResponse(response);
      return response;
    } on TimeoutException {
      if (retryCount < NetworkConfig.maxRetries) {
        await Future.delayed(NetworkConfig.retryDelay);
        return _safeRequest(request: request, retryCount: retryCount + 1);
      }
      throw NetworkException('Request timed out', NetworkErrorType.timeout);
    } on SocketException {
      throw NetworkException(
          'No internet connection', NetworkErrorType.noConnection);
    } on HttpException catch (e) {
      throw NetworkException(
          'HTTP error: ${e.message}', NetworkErrorType.serverError);
    } on NetworkException {
      rethrow;
    } catch (e) {
      throw NetworkException('Unknown error: $e', NetworkErrorType.unknown);
    }
  }

  void _validateResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    throw NetworkException(
      'Request failed with status ${response.statusCode}: ${response.body}',
      NetworkException.fromStatusCode(response.statusCode),
      statusCode: response.statusCode,
    );
  }

  T _decodeJson<T>(String body, T Function(dynamic) decoder) {
    try {
      return decoder(jsonDecode(body));
    } on FormatException catch (e) {
      throw NetworkException(
          'Invalid JSON response: $e', NetworkErrorType.serverError);
    }
  }

  void _emitNotifications() {
    if (_notificationsController != null &&
        !_notificationsController!.isClosed) {
      _notificationsController!.add(List.unmodifiable(_cachedNotifications));
    }
  }

  void _emitUnreadCount(int count) {
    _cachedUnreadCount = count < 0 ? 0 : count;
    if (_unreadCountController != null && !_unreadCountController!.isClosed) {
      _unreadCountController!.add(_cachedUnreadCount);
    }
  }

  Future<List<NotificationModel>> _internalFetchNotifications(
    String token, {
    int page = 1,
    int perPage = 20,
  }) async {
    final headers = _buildHeaders(token);
    final response = await _safeRequest(
      request: () => _client.get(
        Uri.parse('$_baseUrl/notifications?page=$page&per_page=$perPage'),
        headers: headers,
      ),
    );

    final Map<String, dynamic> responseData =
        _decodeJson(response.body, (json) => json as Map<String, dynamic>);
    _currentPage = (responseData['current_page'] as num?)?.toInt() ?? page;
    _lastPage = (responseData['last_page'] as num?)?.toInt() ?? 1;

    if (responseData.containsKey('unread_count')) {
      final serverUnread = (responseData['unread_count'] as num?)?.toInt();
      if (serverUnread != null) {
        _emitUnreadCount(serverUnread);
      }
    }

    final List<dynamic> data = responseData['data'] as List<dynamic>? ?? [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(NotificationModel.fromJson)
        .toList();
  }

  Future<void> loadMoreNotifications() async {
    if (_token == null || _isLoadingMore || !hasMore) return;
    if (_notificationsController == null || _notificationsController!.isClosed) {
      return;
    }

    _isLoadingMore = true;
    try {
      final nextItems =
          await _internalFetchNotifications(_token!, page: _currentPage + 1);
      final existingIds = _cachedNotifications.map((n) => n.id).toSet();
      final fresh =
          nextItems.where((n) => !existingIds.contains(n.id)).toList();
      _cachedNotifications = [..._cachedNotifications, ...fresh];
      _emitNotifications();
    } catch (e) {
      debugPrint('Failed to load more notifications: $e');
    } finally {
      _isLoadingMore = false;
    }
  }

  Future<int> _internalFetchUnreadCount(String token) async {
    final headers = _buildHeaders(token);
    final uri = Uri.parse('$_baseUrl/notifications/unread-count');
    final response = await _safeRequest(
      request: () => _client.get(uri, headers: headers),
    );
    final Map<String, dynamic> responseData =
        _decodeJson(response.body, (json) => json as Map<String, dynamic>);
    return (responseData['unread_count'] as num?)?.toInt() ?? 0;
  }

  Future<void> fetchLatestNotifications() async {
    if (_token == null || _isFetchingList) return;
    if (_notificationsController == null || _notificationsController!.isClosed) {
      return;
    }

    _isFetchingList = true;
    try {
      final notifications = await _internalFetchNotifications(_token!, page: 1);
      _cachedNotifications = notifications;
      _emitNotifications();
    } catch (e) {
      if (_notificationsController != null &&
          !_notificationsController!.isClosed) {
        _notificationsController!.addError(e);
      }
    } finally {
      _isFetchingList = false;
    }
  }

  Future<void> fetchLatestUnreadCount() async {
    if (_token == null) {
      _emitUnreadCount(0);
      return;
    }
    if (_isFetchingUnread ||
        _unreadCountController == null ||
        _unreadCountController!.isClosed) {
      return;
    }

    _isFetchingUnread = true;
    try {
      final count = await _internalFetchUnreadCount(_token!);
      _emitUnreadCount(count);
    } catch (e) {
      debugPrint('Error fetching unread count: $e');
      // Keep last known count instead of disrupting UI chrome.
    } finally {
      _isFetchingUnread = false;
    }
  }

  Stream<List<NotificationModel>> getNotificationsStream() {
    if (_notificationsController == null || _notificationsController!.isClosed) {
      _notificationsController =
          StreamController<List<NotificationModel>>.broadcast(
        onListen: () {
          if (_cachedNotifications.isNotEmpty) {
            _emitNotifications();
          }
          fetchLatestNotifications();
        },
      );
      _pollingTimer?.cancel();
      _pollingTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        if (_notificationsController?.hasListener ?? false) {
          fetchLatestNotifications();
        }
      });
    } else if (_cachedNotifications.isNotEmpty) {
      Future.microtask(_emitNotifications);
    }
    return _notificationsController!.stream;
  }

  Stream<int> getUnreadNotificationsCountStream() {
    if (_unreadCountController == null || _unreadCountController!.isClosed) {
      _unreadCountController = StreamController<int>.broadcast(
        onListen: () {
          _emitUnreadCount(_cachedUnreadCount);
          if (_token != null) {
            fetchLatestUnreadCount();
          }
        },
      );
      _unreadCountPollingTimer?.cancel();
      _unreadCountPollingTimer =
          Timer.periodic(const Duration(seconds: 30), (_) {
        if (_token != null && (_unreadCountController?.hasListener ?? false)) {
          fetchLatestUnreadCount();
        }
      });
    }
    return _unreadCountController!.stream;
  }

  /// Optimistically marks [notificationId] read in memory/streams and persists
  /// to the backend, rolling back if the request fails.
  Future<Result<void>> markNotificationAsRead(String notificationId) async {
    if (_token == null) {
      return Result.failure(
          NetworkException('Not authenticated', NetworkErrorType.unauthorized));
    }

    final previousList = List<NotificationModel>.from(_cachedNotifications);
    final previousUnread = _cachedUnreadCount;
    bool changed = false;

    _cachedNotifications = _cachedNotifications.map((item) {
      if (item.id == notificationId && !item.isRead) {
        changed = true;
        return item.copyWith(isRead: true);
      }
      return item;
    }).toList();

    if (changed) {
      _emitNotifications();
      _emitUnreadCount(previousUnread - 1);
    }

    try {
      final headers = _buildHeaders(_token!);
      final response = await _safeRequest(
        request: () => _client.post(
          Uri.parse('$_baseUrl/notifications/$notificationId/mark-as-read'),
          headers: headers,
        ),
      );
      if (response.body.trim().isNotEmpty) {
        try {
          final body = jsonDecode(response.body);
          if (body is Map<String, dynamic> && body.containsKey('unread_count')) {
            final serverUnread = (body['unread_count'] as num?)?.toInt();
            if (serverUnread != null) {
              _emitUnreadCount(serverUnread);
            }
          }
        } on FormatException {
          // Ignore non-JSON acknowledgment body.
        }
      }
      return Result.success(null);
    } on NetworkException catch (e) {
      if (changed) {
        _cachedNotifications = previousList;
        _emitNotifications();
        _emitUnreadCount(previousUnread);
      }
      return Result.failure(e);
    }
  }

  /// Optimistically marks all cached notifications as read and syncs with backend.
  Future<Result<void>> markAllAsRead() async {
    if (_token == null) {
      return Result.failure(
          NetworkException('Not authenticated', NetworkErrorType.unauthorized));
    }

    final previousList = List<NotificationModel>.from(_cachedNotifications);
    final previousUnread = _cachedUnreadCount;

    _cachedNotifications = _cachedNotifications
        .map((item) => item.isRead ? item : item.copyWith(isRead: true))
        .toList();
    _emitNotifications();
    _emitUnreadCount(0);

    try {
      final headers = _buildHeaders(_token!);
      await _safeRequest(
        request: () => _client.post(
          Uri.parse('$_baseUrl/notifications/mark-all-as-read'),
          headers: headers,
        ),
      );
      return Result.success(null);
    } on NetworkException catch (e) {
      _cachedNotifications = previousList;
      _emitNotifications();
      _emitUnreadCount(previousUnread);
      return Result.failure(e);
    }
  }

  void dispose() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
    _notificationsController?.close();
    _notificationsController = null;
    _unreadCountPollingTimer?.cancel();
    _unreadCountPollingTimer = null;
    _unreadCountController?.close();
    _unreadCountController = null;
    _cachedNotifications = [];
    _cachedUnreadCount = 0;
    _currentPage = 1;
    _lastPage = 1;
    _isLoadingMore = false;
    _isFetchingList = false;
    _isFetchingUnread = false;
  }
}
