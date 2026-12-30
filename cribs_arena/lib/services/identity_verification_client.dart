import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cribs_arena/constants.dart';
import 'package:cribs_arena/services/auth_service.dart';
import 'package:http/http.dart' as http;

/// Shared HTTP client helper for NIN, BVN, and vNIN verification endpoints.
/// Handles timeouts, clean error message extraction, and resource cleanup.
class IdentityVerificationClient {
  static const Duration _timeout = Duration(seconds: 25);

  final http.Client _client;
  final AuthService _authService;
  final bool _ownsClient;

  IdentityVerificationClient({
    http.Client? client,
    AuthService? authService,
  })  : _ownsClient = client == null,
        _client = client ?? http.Client(),
        _authService = authService ?? AuthService();

  Future<String> _requireToken() async {
    final token = await _authService.getToken();
    if (token == null || token.trim().isEmpty) {
      throw Exception('Authentication token not found');
    }
    return token;
  }

  Map<String, dynamic> _decodeResponseMap(
    http.Response response, {
    required String fallbackError,
  }) {
    Map<String, dynamic>? parsed;
    if (response.body.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          parsed = decoded;
        }
      } on FormatException {
        parsed = null;
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return parsed ?? <String, dynamic>{};
    }

    final message = parsed?['message']?.toString() ??
        parsed?['error']?.toString() ??
        fallbackError;
    throw Exception(message);
  }

  Future<Map<String, dynamic>> initiate({
    required String endpoint,
    required Map<String, dynamic> body,
    required String fallbackError,
  }) async {
    final token = await _requireToken();
    final filteredBody = Map<String, dynamic>.fromEntries(
      body.entries.where(
        (e) => e.value != null && e.value.toString().trim().isNotEmpty,
      ),
    );

    try {
      final response = await _client
          .post(
            Uri.parse('$kBaseUrl$endpoint'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(filteredBody),
          )
          .timeout(_timeout);

      return _decodeResponseMap(response, fallbackError: fallbackError);
    } on TimeoutException {
      throw Exception('Verification request timed out. Please try again.');
    } on SocketException {
      throw Exception('No internet connection. Check your network and retry.');
    }
  }

  Future<Map<String, dynamic>> checkExisting(String type) async {
    final token = await _requireToken();
    try {
      final response = await _client.get(
        Uri.parse('$kBaseUrl/verify/check/$type'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(_timeout);

      return _decodeResponseMap(
        response,
        fallbackError: 'Failed to check existing verification',
      );
    } on TimeoutException {
      throw Exception('Status check timed out.');
    } on SocketException {
      throw Exception('No internet connection.');
    }
  }

  Future<Map<String, dynamic>> getStatus(
    String verificationId, {
    required String fallbackError,
  }) async {
    final token = await _requireToken();
    try {
      final response = await _client.get(
        Uri.parse('$kBaseUrl/verify/status/$verificationId'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(_timeout);

      return _decodeResponseMap(response, fallbackError: fallbackError);
    } on TimeoutException {
      throw Exception('Verification status request timed out.');
    } on SocketException {
      throw Exception('No internet connection.');
    }
  }

  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
  }
}
