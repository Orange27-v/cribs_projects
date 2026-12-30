import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:cribs_arena/constants.dart';
import 'package:cribs_arena/services/socket_service.dart';

class ChatService {
  static final ChatService _instance = ChatService._internal();
  factory ChatService() => _instance;

  final String baseUrl = kChatBaseUrl;

  ChatService._internal() {
    SocketService.messageStream.listen(_handleNewMessage);

    SocketService.conversationUpdateStream.listen((_) {
      if (_currentUserId != null) {
        _fetchAndEmitConversations(_currentUserId!, force: true);
      }
    });

    SocketService.onlineStatusStream.listen(_handleOnlineStatusUpdate);
  }

  List<Map<String, dynamic>> _conversations = [];
  String? _currentUserId;
  DateTime? _lastConversationsFetch;
  bool _isFetchingConversations = false;

  final _conversationsController =
      StreamController<List<Map<String, dynamic>>>.broadcast();
  final _messagesController =
      StreamController<List<Map<String, dynamic>>>.broadcast();
  final _unreadCountController = StreamController<int>.broadcast();

  List<Map<String, dynamic>> _currentMessages = [];
  String? _activeConversationId;
  String? _oldestMessageCursor;
  bool _hasMoreMessages = false;
  bool _isLoadingOlderMessages = false;

  String? get activeConversationId => _activeConversationId;
  bool get hasMoreMessages => _hasMoreMessages;
  bool get isLoadingOlderMessages => _isLoadingOlderMessages;

  void clearActiveConversation() {
    _activeConversationId = null;
  }

  Future<String> findOrCreateConversation({
    required String userId,
    required String agentId,
    required String userName,
    required String userAvatar,
    required String agentName,
    required String agentAvatar,
    List<String>? tags,
  }) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/conversations'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'userId': userId,
            'agentId': agentId,
            'userName': userName,
            'userAvatar': userAvatar,
            'agentName': agentName,
            'agentAvatar': agentAvatar,
            'tags': tags ?? [],
          }),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return data['id'].toString();
    }
    throw Exception('Failed to create conversation: ${response.body}');
  }

  Stream<List<Map<String, dynamic>>> getConversationsStream(String userId) {
    _currentUserId = userId;
    if (_conversations.isNotEmpty) {
      Future.microtask(() {
        if (!_conversationsController.isClosed) {
          _conversationsController.add(List.from(_conversations));
        }
      });
    }
    _fetchAndEmitConversations(userId);
    return _conversationsController.stream;
  }

  Future<void> _fetchAndEmitConversations(
    String userId, {
    bool force = false,
  }) async {
    if (_isFetchingConversations) return;
    if (!force &&
        _lastConversationsFetch != null &&
        DateTime.now().difference(_lastConversationsFetch!) <
            const Duration(seconds: 4)) {
      return;
    }

    _isFetchingConversations = true;
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/conversations/$userId'))
          .timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) {
        _lastConversationsFetch = DateTime.now();
        final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;
        _conversations = List<Map<String, dynamic>>.from(data);

        _conversations.sort((a, b) {
          final aRaw = a['last_message']?['created_at']?.toString();
          final bRaw = b['last_message']?['created_at']?.toString();
          final aTime = (aRaw != null ? DateTime.tryParse(aRaw) : null) ??
              DateTime.fromMillisecondsSinceEpoch(0);
          final bTime = (bRaw != null ? DateTime.tryParse(bRaw) : null) ??
              DateTime.fromMillisecondsSinceEpoch(0);
          return bTime.compareTo(aTime);
        });

        _conversationsController.add(List.from(_conversations));
        _emitUnreadCount();
      } else if (_conversations.isEmpty) {
        _conversationsController
            .addError('Failed to load conversations (${response.statusCode})');
      }
    } catch (e) {
      if (_conversations.isEmpty) {
        _conversationsController.addError('Connection error: $e');
      }
    } finally {
      _isFetchingConversations = false;
    }
  }

  void _handleOnlineStatusUpdate(Map<String, dynamic> event) {
    final userId = event['userId']?.toString();
    final isOnline = event['isOnline'] == true;
    if (userId == null) return;

    bool changed = false;
    for (final conv in _conversations) {
      final other = conv['other_participant'];
      if (other is Map && other['id']?.toString() == userId) {
        other['is_online'] = isOnline;
        changed = true;
      }
    }
    if (changed) {
      _conversationsController.add(List.from(_conversations));
    }
  }

  /// Adds an optimistic pending message immediately before server acknowledgment arrives.
  void addOptimisticMessage({
    required String clientTempId,
    required String conversationId,
    required String senderId,
    required String text,
    String messageType = 'text',
    Map<String, dynamic>? propertyData,
  }) {
    if (_activeConversationId != conversationId) return;
    _currentMessages.add({
      'id': clientTempId,
      '_clientTempId': clientTempId,
      'conversationId': conversationId,
      'senderId': senderId,
      'text': text,
      'messageType': messageType,
      if (propertyData != null) 'propertyData': propertyData,
      'timestamp': DateTime.now().toUtc().toIso8601String(),
      '_deliveryStatus': 'sending',
    });
    _messagesController.add(List.from(_currentMessages));
  }

  void _handleNewMessage(Map<String, dynamic> message) {
    final convId = message['conversationId']?.toString();
    if (convId == null) return;

    if (_activeConversationId == convId) {
      final messageId = (message['_id'] ?? message['id'])?.toString();
      final senderId =
          (message['senderId'] ?? message['fromId'])?.toString() ?? '';
      final normalizedMessage = Map<String, dynamic>.from(message)
        ..['senderId'] = senderId
        ..['_deliveryStatus'] = 'sent';

      // Reconcile optimistic pending message if this is the server ack for our own message.
      final pendingIndex = _currentMessages.indexWhere((m) {
        if (m['_deliveryStatus'] != 'sending') return false;
        return m['senderId']?.toString() == senderId &&
            m['text']?.toString() == normalizedMessage['text']?.toString();
      });

      if (pendingIndex != -1) {
        _currentMessages[pendingIndex] = normalizedMessage;
        _messagesController.add(List.from(_currentMessages));
      } else {
        final isDuplicate = _currentMessages.any((m) {
          final existingId = (m['_id'] ?? m['id'])?.toString();
          return existingId != null &&
              messageId != null &&
              existingId == messageId;
        });
        if (!isDuplicate && messageId != null) {
          _currentMessages.add(normalizedMessage);
          _messagesController.add(List.from(_currentMessages));
        }
      }
    }

    final index =
        _conversations.indexWhere((c) => c['id']?.toString() == convId);
    if (index != -1) {
      final conv = Map<String, dynamic>.from(_conversations[index]);
      final msgType = message['messageType']?.toString();
      String preview = message['text']?.toString() ?? '';
      if (msgType == 'location') {
        preview = '📍 Shared a location';
      } else if (msgType == 'property') {
        preview = '🏠 Property inquiry';
      }

      conv['last_message'] = {
        'message': preview,
        'created_at':
            message['timestamp'] ?? DateTime.now().toUtc().toIso8601String(),
      };

      final senderId = (message['senderId'] ?? message['fromId'])?.toString();
      if (senderId != null &&
          senderId != _currentUserId &&
          _activeConversationId != convId) {
        conv['unread_count'] = (conv['unread_count'] as int? ?? 0) + 1;
      }

      _conversations.removeAt(index);
      _conversations.insert(0, conv);
      _conversationsController.add(List.from(_conversations));
      _emitUnreadCount();
    } else if (_currentUserId != null) {
      _fetchAndEmitConversations(_currentUserId!, force: true);
    }
  }

  void _emitUnreadCount() {
    int totalUnread = 0;
    for (final conversation in _conversations) {
      totalUnread += (conversation['unread_count'] as int? ?? 0);
    }
    _unreadCountController.add(totalUnread);
  }

  Stream<int> getUnreadCountStream(String userId) {
    final isNewUser = _currentUserId != userId;
    _currentUserId = userId;
    Future.microtask(_emitUnreadCount);
    if (isNewUser || _conversations.isEmpty) {
      _fetchAndEmitConversations(userId);
    }
    return _unreadCountController.stream;
  }

  Future<void> refreshConversations(String userId) async {
    _currentUserId = userId;
    await _fetchAndEmitConversations(userId, force: true);
  }

  Stream<List<Map<String, dynamic>>> getMessagesStream(String conversationId) {
    _activeConversationId = conversationId;
    _currentMessages = [];
    _oldestMessageCursor = null;
    _hasMoreMessages = false;
    refreshMessages(conversationId);
    return _messagesController.stream;
  }

  Future<void> refreshMessages(String conversationId, {int limit = 30}) async {
    _activeConversationId = conversationId;
    try {
      final response = await http
          .get(Uri.parse(
              '$baseUrl/messages/$conversationId?paginated=1&limit=$limit'))
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic> &&
            decoded['messages'] is List<dynamic>) {
          _currentMessages =
              List<Map<String, dynamic>>.from(decoded['messages'] as List);
          _hasMoreMessages = decoded['hasMore'] == true;
          _oldestMessageCursor = decoded['nextCursor']?.toString();
        } else if (decoded is List) {
          _currentMessages = List<Map<String, dynamic>>.from(decoded);
          _hasMoreMessages = false;
        }
        _messagesController.add(List.from(_currentMessages));
      }
    } catch (_) {
      // Retain existing cache if refresh fails transiently.
    }
  }

  Future<bool> loadOlderMessages(String conversationId,
      {int limit = 30}) async {
    if (_isLoadingOlderMessages ||
        !_hasMoreMessages ||
        _oldestMessageCursor == null) {
      return false;
    }

    _isLoadingOlderMessages = true;
    try {
      final encodedCursor = Uri.encodeQueryComponent(_oldestMessageCursor!);
      final response = await http
          .get(Uri.parse(
              '$baseUrl/messages/$conversationId?paginated=1&limit=$limit&before=$encodedCursor'))
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final older =
            List<Map<String, dynamic>>.from(decoded['messages'] as List? ?? []);
        _hasMoreMessages = decoded['hasMore'] == true;
        _oldestMessageCursor = decoded['nextCursor']?.toString();

        if (older.isNotEmpty) {
          final existingIds = _currentMessages
              .map((m) => (m['_id'] ?? m['id'])?.toString())
              .whereType<String>()
              .toSet();
          final freshOlder = older.where((m) {
            final id = (m['_id'] ?? m['id'])?.toString();
            return id == null || !existingIds.contains(id);
          }).toList();

          _currentMessages = [...freshOlder, ..._currentMessages];
          _messagesController.add(List.from(_currentMessages));
          return true;
        }
      }
    } catch (_) {
    } finally {
      _isLoadingOlderMessages = false;
    }
    return false;
  }

  Future<void> markAsRead(String conversationId, String userId) async {
    try {
      await http
          .put(
            Uri.parse('$baseUrl/conversations/$conversationId/read'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'userId': userId}),
          )
          .timeout(const Duration(seconds: 10));

      final index = _conversations
          .indexWhere((c) => c['id']?.toString() == conversationId);
      if (index != -1) {
        _conversations[index]['unread_count'] = 0;
        _conversationsController.add(List.from(_conversations));
        _emitUnreadCount();
      }
    } catch (_) {}
  }

  Future<void> deleteConversation(String conversationId) async {
    await http
        .delete(Uri.parse('$baseUrl/conversations/$conversationId'))
        .timeout(const Duration(seconds: 15));
    _conversations.removeWhere((c) => c['id']?.toString() == conversationId);
    _conversationsController.add(List.from(_conversations));
    _emitUnreadCount();
  }

  Future<void> deleteMessages(
      String conversationId, List<String> messageIds) async {
    await http
        .delete(
          Uri.parse('$baseUrl/messages/batch'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'messageIds': messageIds}),
        )
        .timeout(const Duration(seconds: 15));
    await refreshMessages(conversationId);
  }
}
