import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:cribs_arena/constants.dart';

class SocketService {
  static io.Socket? _socket;
  static String? _connectedUserId;

  @visibleForTesting
  static bool skipConnectInTests = false;

  static final StreamController<Map<String, dynamic>> _messageController =
      StreamController<Map<String, dynamic>>.broadcast();
  static final StreamController<Map<String, dynamic>> _onlineStatusController =
      StreamController<Map<String, dynamic>>.broadcast();
  static final StreamController<String> _conversationUpdateController =
      StreamController<String>.broadcast();
  static final StreamController<bool> _connectionStateController =
      StreamController<bool>.broadcast();
  static final StreamController<String> _messageErrorController =
      StreamController<String>.broadcast();

  static Stream<Map<String, dynamic>> get messageStream =>
      _messageController.stream;
  static Stream<Map<String, dynamic>> get onlineStatusStream =>
      _onlineStatusController.stream;
  static Stream<String> get conversationUpdateStream =>
      _conversationUpdateController.stream;
  static Stream<bool> get connectionStateStream =>
      _connectionStateController.stream;
  static Stream<String> get messageErrorStream =>
      _messageErrorController.stream;

  static void connect(String userId) {
    if (skipConnectInTests || userId.isEmpty) return;

    if (_socket != null && _socket!.connected) {
      if (_connectedUserId == userId) {
        return;
      }
      disconnect();
    } else if (_socket != null) {
      // Dispose stale disconnected socket instance before creating a fresh one.
      _socket?.dispose();
      _socket = null;
    }

    _connectedUserId = userId;
    debugPrint('🔌 Connecting socket for $userId -> $kChatBaseUrl');

    _socket = io.io(
      kChatBaseUrl,
      io.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .enableReconnection()
          .setReconnectionDelay(1500)
          .setReconnectionDelayMax(8000)
          .disableAutoConnect()
          .build(),
    );

    _socket!.onConnect((_) {
      debugPrint('✅ Socket connected for $userId');
      _connectionStateController.add(true);
      _socket?.emit('register', userId);
    });

    _socket!.on('new_message', (data) {
      final parsed = _normalizeMap(data);
      if (parsed != null) _messageController.add(parsed);
    });

    _socket!.on('message_sent', (data) {
      final parsed = _normalizeMap(data);
      if (parsed != null) _messageController.add(parsed);
    });

    _socket!.on('user_online_status', (data) {
      final parsed = _normalizeMap(data);
      if (parsed != null) _onlineStatusController.add(parsed);
    });

    _socket!.on('conversation_updated', (data) {
      final parsed = _normalizeMap(data);
      final convId = parsed?['conversationId']?.toString();
      if (convId != null && convId.isNotEmpty) {
        _conversationUpdateController.add(convId);
      }
    });

    _socket!.on('message_error', (data) {
      final parsed = _normalizeMap(data);
      final error = parsed?['error']?.toString() ?? 'Failed to send message';
      debugPrint('❌ Message error: $error');
      _messageErrorController.add(error);
    });

    _socket!.onConnectError((err) {
      debugPrint('❌ Socket connection error: $err');
      _connectionStateController.add(false);
    });

    _socket!.onError((err) {
      debugPrint('❌ Socket error: $err');
    });

    _socket!.onDisconnect((_) {
      debugPrint('🔌 Socket disconnected');
      _connectionStateController.add(false);
    });

    _socket!.connect();
  }

  static Map<String, dynamic>? _normalizeMap(dynamic data) {
    if (data == null) return null;
    if (data is Map) return Map<String, dynamic>.from(data);
    if (data is String) {
      try {
        final decoded = jsonDecode(data);
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    return null;
  }

  static bool sendMessage(Map<String, dynamic> messageData) {
    if (_socket != null && _socket!.connected) {
      _socket!.emit('send_message', jsonEncode(messageData));
      return true;
    }
    debugPrint('❌ Socket not connected, cannot send message.');
    return false;
  }

  static void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
    _connectedUserId = null;
    _connectionStateController.add(false);
  }

  static bool isConnected() => _socket?.connected ?? false;
}
