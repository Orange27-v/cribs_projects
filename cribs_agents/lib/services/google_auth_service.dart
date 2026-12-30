import 'dart:async';
import 'dart:io';

import 'package:cribs_agents/core/config/app_config.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'auth_service.dart';

/// Encapsulates Google Cloud OAuth 2.0 Sign-In (`google_sign_in` v7) without FirebaseAuth.
class GoogleAuthService {
  static Future<void>? _initFuture;

  final Future<String?> Function()? _idTokenFetcher;

  GoogleAuthService({Future<String?> Function()? idTokenFetcher})
      : _idTokenFetcher = idTokenFetcher;

  Future<void> _ensureInitialized() {
    if (_initFuture != null) return _initFuture!;
    final clientId = (!kIsWeb && Platform.isIOS)
        ? AppConfig.googleIOSClientId
        : null;
    _initFuture = GoogleSignIn.instance.initialize(
      clientId: clientId,
      serverClientId: AppConfig.googleWebClientId,
    );
    return _initFuture!;
  }

  /// Prompts the user to pick a Google account and returns its verifiable ID token,
  /// or `null` if cancelled.
  Future<String?> signInAndGetIdToken() async {
    final fetcher = _idTokenFetcher;
    if (fetcher != null) {
      return fetcher();
    }

    try {
      await _ensureInitialized();
      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        throw const AgentAuthException(
          'Google Sign-In is not supported on this device.',
        );
      }

      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const AgentAuthException(
          'Google did not return a verification token. Check OAuth Web Client ID configuration.',
        );
      }
      return idToken;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return null;
      }
      throw AgentAuthException(
        e.description?.isNotEmpty == true
            ? e.description!
            : 'Google Sign-In failed (${e.code.name}).',
      );
    }
  }

  /// Clears Google Sign-In state quietly during logout so another account can be picked later.
  static Future<void> signOutQuietly() async {
    if (_initFuture == null) return;
    try {
      await _initFuture;
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
  }
}
