import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cribs_arena/constants.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class _NonRetryableBookingException implements Exception {
  final String message;
  const _NonRetryableBookingException(this.message);

  @override
  String toString() => message;
}

class BookingService {
  static const Duration _timeout = Duration(seconds: 30);
  static const int _maxRetries = 3;
  static const int _baseDelaySeconds = 2;

  final http.Client _client;
  final bool _ownsClient;
  String? _cachedToken;

  BookingService({http.Client? client})
      : _ownsClient = client == null,
        _client = client ?? http.Client();

  Future<String?> _getToken() async {
    if (_cachedToken != null) return _cachedToken;

    final prefs = await SharedPreferences.getInstance();
    _cachedToken = prefs.getString(kAuthTokenKey);
    return _cachedToken;
  }

  void clearTokenCache() {
    _cachedToken = null;
  }

  String _extractErrorMessage(int statusCode, String body) {
    if (body.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(body);
        if (decoded is Map<String, dynamic> && decoded['message'] != null) {
          return decoded['message'].toString();
        }
      } on FormatException {
        // Fall through to generic status message.
      }
    }
    return 'Request failed ($statusCode)';
  }

  Future<http.Response> _request(
    String url, {
    String method = 'POST',
    Map<String, dynamic>? body,
    bool authenticated = true,
  }) async {
    final uri = Uri.parse(url);
    final token = authenticated ? await _getToken() : null;

    if (authenticated && token == null) {
      throw const _NonRetryableBookingException(
        'Authentication token not found',
      );
    }

    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (authenticated && token != null) 'Authorization': 'Bearer $token',
    };

    for (int attempt = 0; attempt < _maxRetries; attempt++) {
      try {
        final response = await _makeRequest(uri, method, headers, body);

        if (response.statusCode >= 200 && response.statusCode < 300) {
          return response;
        }

        if (response.statusCode == 401) {
          clearTokenCache();
          throw const _NonRetryableBookingException(
            'Unauthorized: Please login again',
          );
        }

        // Permanent 4xx client/validation errors should fail fast without retries.
        if (response.statusCode >= 400 &&
            response.statusCode < 500 &&
            response.statusCode != 429) {
          throw _NonRetryableBookingException(
            _extractErrorMessage(response.statusCode, response.body),
          );
        }

        if (attempt < _maxRetries - 1) {
          await Future.delayed(
              Duration(seconds: _baseDelaySeconds * (attempt + 1)));
          continue;
        }

        throw Exception(
            _extractErrorMessage(response.statusCode, response.body));
      } on _NonRetryableBookingException {
        rethrow;
      } on SocketException {
        if (attempt == _maxRetries - 1) {
          throw Exception('No internet connection');
        }
        await Future.delayed(
            Duration(seconds: _baseDelaySeconds * (attempt + 1)));
      } on TimeoutException {
        if (attempt == _maxRetries - 1) {
          throw Exception('Request timeout');
        }
        await Future.delayed(
            Duration(seconds: _baseDelaySeconds * (attempt + 1)));
      } catch (e) {
        if (attempt == _maxRetries - 1) {
          rethrow;
        }
        await Future.delayed(
            Duration(seconds: _baseDelaySeconds * (attempt + 1)));
      }
    }

    throw Exception('Too many failed attempts for $url');
  }

  Future<http.Response> _makeRequest(
    Uri uri,
    String method,
    Map<String, String> headers,
    Map<String, dynamic>? body,
  ) async {
    switch (method.toUpperCase()) {
      case 'GET':
        return await _client.get(uri, headers: headers).timeout(_timeout);
      case 'POST':
        return await _client
            .post(uri,
                headers: headers, body: body != null ? jsonEncode(body) : null)
            .timeout(_timeout);
      default:
        throw _NonRetryableBookingException('Unsupported HTTP method: $method');
    }
  }

  Future<http.Response> bookInspection(Map<String, dynamic> data) async {
    return await _request(
      '$kUserBaseUrl/inspections',
      body: data,
    );
  }

  Future<List<dynamic>> getMyBookings() async {
    final response = await _request(
      '$kUserBaseUrl/bookings',
      method: 'GET',
    );
    return jsonDecode(response.body) as List<dynamic>;
  }

  Future<Map<String, dynamic>> initializePaystackTransaction(
      double amount, String email, Map<String, dynamic> metadata) async {
    final response = await _request(
      '$kUserBaseUrl/paystack/initialize',
      method: 'POST',
      body: {
        'amount': amount,
        'email': email,
        'metadata': metadata,
      },
    );

    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> finalizeBooking({
    required int agentId,
    int? propertyDbId,
    required String paystackReference,
    required String inspectionDate,
    required String inspectionTime,
    required double amount,
    required String paymentMethod,
  }) async {
    final response = await _request(
      '$kUserBaseUrl/bookings/finalize',
      method: 'POST',
      body: {
        'agent_id': agentId,
        if (propertyDbId != null) 'property_id': propertyDbId,
        'paystack_reference': paystackReference,
        'inspection_date': inspectionDate,
        'inspection_time': inspectionTime,
        'amount': amount,
        'payment_method': paymentMethod,
      },
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw Exception(
        _extractErrorMessage(response.statusCode, response.body));
  }

  /// Fetches the current platform fee from the backend.
  Future<double> getPlatformFee() async {
    final response = await _request(
      '$kBaseUrl/general/platform-fee',
      method: 'GET',
      authenticated: false,
    ).timeout(const Duration(seconds: 4));

    final data = jsonDecode(response.body);
    if (data is Map<String, dynamic> &&
        data['success'] == true &&
        data['data'] != null) {
      return (data['data']['platform_fee'] as num).toDouble();
    }
    throw Exception('Invalid platform fee response');
  }

  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
    clearTokenCache();
  }
}
