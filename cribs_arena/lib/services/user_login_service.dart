import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cribs_arena/constants.dart';
import 'package:http/http.dart' as http;

import 'auth_service.dart';

class LoginAuthException implements Exception {
  final String message;
  final int? statusCode;
  final String? errorCode;

  const LoginAuthException(
    this.message, {
    this.statusCode,
    this.errorCode,
  });

  bool get isAccountNotFound =>
      errorCode == 'account_not_found' || statusCode == 404;

  bool get isIncorrectPassword => errorCode == 'incorrect_password';

  @override
  String toString() => message;
}

class UserLoginService {
  final AuthService _authService;
  final http.Client _client;

  UserLoginService(this._authService, {http.Client? client})
      : _client = client ?? http.Client();

  Future<http.Response> login({
    required String email,
    required String password,
    String? fcmToken,
    String? platform,
  }) async {
    final body = <String, dynamic>{
      'email': email,
      'password': password,
      if (fcmToken != null && fcmToken.isNotEmpty) 'fcm_token': fcmToken,
      if (platform != null && platform.isNotEmpty) 'platform': platform,
    };

    try {
      final response = await _client
          .post(
            Uri.parse('$kUserBaseUrl/login'),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        try {
          final decoded = jsonDecode(response.body);
          if (decoded is Map<String, dynamic>) {
            final token = decoded['token']?.toString();
            if (token != null && token.isNotEmpty) {
              await _authService.saveToken(token);
            }
          }
          return response;
        } on FormatException {
          throw const LoginAuthException(
            'Unexpected response from server. Please try again.',
          );
        }
      }

      if (response.statusCode == 403) {
        return response;
      }

      String errorMessage = 'Login failed (${response.statusCode}).';
      String? errorCode;
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          errorCode = decoded['error_code']?.toString();
          errorMessage = decoded['message']?.toString() ??
              decoded['error']?.toString() ??
              errorMessage;
        }
      } on FormatException {
        // Keep HTTP fallback message.
      }

      throw LoginAuthException(
        errorMessage,
        statusCode: response.statusCode,
        errorCode: errorCode,
      );
    } on TimeoutException {
      throw const LoginAuthException(
        'Login request timed out. Please try again.',
      );
    } on SocketException {
      throw const LoginAuthException(
        'No internet connection. Check your network and try again.',
      );
    }
  }

  /// Exchanges a verified Google Sign-In ID token for a Sanctum auth session.
  Future<Map<String, dynamic>> loginWithGoogle({
    required String idToken,
    String? fcmToken,
    String? platform,
  }) async {
    final body = <String, dynamic>{
      'id_token': idToken,
      if (fcmToken != null && fcmToken.isNotEmpty) 'fcm_token': fcmToken,
      if (platform != null && platform.isNotEmpty) 'platform': platform,
    };

    try {
      final response = await _client
          .post(
            Uri.parse('$kUserBaseUrl/google-auth'),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 20));

      final decoded = jsonDecode(response.body);
      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          decoded is Map<String, dynamic>) {
        final token = decoded['token']?.toString();
        if (token != null && token.isNotEmpty) {
          await _authService.saveToken(token);
        }
        return decoded;
      }

      String errorMessage = 'Google sign-in failed (${response.statusCode}).';
      String? errorCode;
      if (decoded is Map<String, dynamic>) {
        errorCode = decoded['error_code']?.toString();
        errorMessage = decoded['message']?.toString() ??
            decoded['error']?.toString() ??
            errorMessage;
      }
      throw LoginAuthException(
        errorMessage,
        statusCode: response.statusCode,
        errorCode: errorCode,
      );
    } on LoginAuthException {
      rethrow;
    } on FormatException {
      throw const LoginAuthException(
        'Unexpected response from server. Please try again.',
      );
    } on TimeoutException {
      throw const LoginAuthException(
        'Google sign-in request timed out. Please try again.',
      );
    } on SocketException {
      throw const LoginAuthException(
        'No internet connection. Check your network and try again.',
      );
    }
  }
}
