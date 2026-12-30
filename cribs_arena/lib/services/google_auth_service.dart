import 'dart:async';
import 'dart:io';

import 'package:cribs_arena/core/config/app_config.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'user_login_service.dart';

/// Encapsulates Google Cloud OAuth 2.0 Sign-In (google_sign_in v7) without FirebaseAuth.
///
/// Ensures [GoogleSignIn.instance.initialize] executes at most once and allows
/// injecting a mock [idTokenFetcher] in widget/unit tests.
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

  /// Prompts the user to pick a Google account and returns the signed ID token,
  /// or `null` if the user cancels the picker.
  Future<String?> signInAndGetIdToken() async {
    final fetcher = _idTokenFetcher;
    if (fetcher != null) {
      return fetcher();
    }

    try {
      await _ensureInitialized();
      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        throw const LoginAuthException(
          'Google Sign-In is not supported on this device.',
        );
      }

      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const LoginAuthException(
          'Google did not return a verification token. Check Web Client ID configuration.',
        );
      }
      return idToken;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return null;
      }
      throw LoginAuthException(
        e.description?.isNotEmpty == true
            ? e.description!
            : 'Google Sign-In failed (${e.code.name}).',
      );
    }
  }

  /// Signs out of Google quietly during app logout so the next user can switch accounts.
  static Future<void> signOutQuietly() async {
    if (_initFuture == null) return;
    try {
      await _initFuture;
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
  }
}
