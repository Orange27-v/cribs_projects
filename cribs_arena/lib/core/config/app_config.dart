import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Centralized runtime environment configuration for Cribs Arena.
///
/// Defaults to production endpoints. Override in `.env` (`USE_LOCAL_BACKEND=true`,
/// `API_MAIN_URL`, or `CHAT_BASE_URL`) when testing against local servers.
class AppConfig {
  AppConfig._();

  static const String _prodMainUrl = 'https://api-n9.cribsarena.com/';
  static const String _prodChatUrl = 'https://node-k8.cribsarena.com';

  /// Google Cloud OAuth 2.0 Web Client ID (used as serverClientId to mint verifiable ID tokens).
  static const String googleWebClientId =
      '718795415484-0m9pq5uslau0gspetu9k8pe595ip0jsk.apps.googleusercontent.com';

  /// Google Cloud OAuth 2.0 iOS Client ID (matches Info.plist GIDClientID).
  static const String googleIOSClientId =
      '718795415484-ri325otdgu4j7ndkmeu9djevfc26a3cs.apps.googleusercontent.com';

  static String _safeEnv(String key) {
    try {
      return dotenv.maybeGet(key)?.trim() ?? '';
    } catch (_) {
      return '';
    }
  }

  static bool get useLocalBackend =>
      _safeEnv('USE_LOCAL_BACKEND').toLowerCase() == 'true';

  static String get _localHost {
    if (!kIsWeb && Platform.isAndroid) return '10.0.2.2';
    return '127.0.0.1';
  }

  /// Root URL for Laravel host (including trailing slash), e.g. `https://api-n9.cribsarena.com/`.
  static String get mainBaseUrl {
    final override = _safeEnv('API_MAIN_URL');
    if (override.isNotEmpty) {
      return override.endsWith('/') ? override : '$override/';
    }
    if (useLocalBackend) {
      return 'http://$_localHost:8000/';
    }
    return _prodMainUrl;
  }

  static String get apiBaseUrl => '${mainBaseUrl}api';
  static String get userApiBaseUrl => '$apiBaseUrl/user';
  static String get agentApiBaseUrl => '$apiBaseUrl/agent';

  /// Base URL for the Node.js + Socket.IO chat service.
  static String get chatBaseUrl {
    final override = _safeEnv('CHAT_BASE_URL');
    if (override.isNotEmpty) {
      return override.endsWith('/')
          ? override.substring(0, override.length - 1)
          : override;
    }
    if (useLocalBackend) {
      return 'http://$_localHost:5001';
    }
    return _prodChatUrl;
  }
}
