import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../constants.dart';

class EmailVerificationService {
  final String baseUrl = kBaseUrl;
  final http.Client _client;

  EmailVerificationService({http.Client? client})
      : _client = client ?? http.Client();

  Map<String, dynamic> _safeDecode(String body) {
    if (body.trim().isEmpty) return <String, dynamic>{};
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
    } on FormatException {
      // Ignore HTML/malformed body.
    }
    return <String, dynamic>{};
  }

  /// Verify email with 4-digit code. Returns optional token/user on success.
  Future<Map<String, dynamic>> verifyEmail({
    required String email,
    required String code,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$baseUrl/user/email/verify'),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'email': email, 'code': code}),
          )
          .timeout(const Duration(seconds: 15));

      return {
        'statusCode': response.statusCode,
        'body': _safeDecode(response.body),
      };
    } on TimeoutException {
      return {
        'statusCode': 408,
        'body': {'message': 'Verification timed out. Please try again.'},
      };
    } on SocketException {
      return {
        'statusCode': 503,
        'body': {'message': 'No internet connection.'},
      };
    } catch (e) {
      return {
        'statusCode': 500,
        'body': {'message': 'Verification error: $e'},
      };
    }
  }

  /// Resend verification code.
  Future<Map<String, dynamic>> resendCode({
    required String email,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$baseUrl/user/email/resend'),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'email': email}),
          )
          .timeout(const Duration(seconds: 15));

      return {
        'statusCode': response.statusCode,
        'body': _safeDecode(response.body),
      };
    } on TimeoutException {
      return {
        'statusCode': 408,
        'body': {'message': 'Request timed out. Please try again.'},
      };
    } on SocketException {
      return {
        'statusCode': 503,
        'body': {'message': 'No internet connection.'},
      };
    } catch (e) {
      return {
        'statusCode': 500,
        'body': {'message': 'Unable to resend code: $e'},
      };
    }
  }
}
