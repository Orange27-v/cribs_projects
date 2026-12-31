import 'dart:convert';

import 'package:cribs_arena/constants.dart';
import 'package:cribs_arena/services/auth_service.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import './google_auth_service.dart';
import './user_login_service.dart';
import './user_registration_service.dart';
import 'firebase_messaging_service.dart';

class UserAuthService extends AuthService {
  final http.Client _client;
  late final UserRegistrationService registrationService;
  late final UserLoginService loginService;

  UserAuthService({http.Client? client}) : _client = client ?? http.Client() {
    registrationService = UserRegistrationService(client: _client);
    loginService = UserLoginService(this, client: _client);
  }

  /// Fetches user profile JSON using stored Bearer token.
  Future<Map<String, dynamic>> fetchUserData() async {
    final token = await getToken();
    if (token == null || token.isEmpty) {
      throw Exception('Authentication token not found. Please log in again.');
    }

    final response = await _client.get(
      Uri.parse('$kUserBaseUrl/profile'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    ).timeout(
      const Duration(seconds: 20),
      onTimeout: () {
        throw Exception('Failed to fetch user data: Request timed out.');
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body) as Map<String, dynamic>;
    } else if (response.statusCode == 401) {
      await clearToken();
      throw Exception('Session expired. Please log in again.');
    } else {
      throw Exception('Failed to fetch user data: ${response.body}');
    }
  }

  /// Saves manual phone, area/address, GPS coordinates, and terms acceptance.
  Future<Map<String, dynamic>> completeOnboarding({
    required String phone,
    required String area,
    double? latitude,
    double? longitude,
    required String termsVersion,
  }) async {
    final token = await getToken();
    if (token == null || token.isEmpty) {
      throw Exception('Session expired. Please sign in with Google again.');
    }

    final response = await _client
        .post(
          Uri.parse('$kUserBaseUrl/complete-onboarding'),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'phone': phone,
            'area': area,
            if (latitude != null) 'latitude': latitude,
            if (longitude != null) 'longitude': longitude,
            'terms_version': termsVersion,
          }),
        )
        .timeout(const Duration(seconds: 20));

    final decoded = jsonDecode(response.body);
    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        decoded is Map<String, dynamic>) {
      return decoded;
    }

    String message = 'Failed to save your details (${response.statusCode}).';
    if (decoded is Map<String, dynamic>) {
      if (decoded['errors'] is Map<String, dynamic>) {
        final errors = decoded['errors'] as Map<String, dynamic>;
        message = errors.values
            .expand((v) => v is List ? v : [v])
            .map((e) => e.toString())
            .join('\n');
      } else {
        message = decoded['message']?.toString() ??
            decoded['error']?.toString() ??
            message;
      }
    }
    throw Exception(message);
  }

  /// Logs out from backend cleanly and clears local session tokens.
  Future<void> logout() async {
    final String? token = await getToken();
    String? fcmToken;
    try {
      final prefs = await SharedPreferences.getInstance();
      fcmToken = prefs.getString('fcm_token');
    } catch (_) {}

    if (token != null) {
      try {
        await _client.post(
          Uri.parse('$kUserBaseUrl/logout'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            if (fcmToken != null && fcmToken.isNotEmpty) 'fcm_token': fcmToken,
          }),
        ).timeout(const Duration(seconds: 10));
      } catch (e) {
        debugPrint('Error during logout API call: $e');
      }
    }

    await clearToken();
    await GoogleAuthService.signOutQuietly();

    try {
      await FirebaseMessagingService.clearFCMToken();
    } catch (e) {
      debugPrint('Error clearing FCM token: $e');
    }
  }

  Future<bool> verifyAuthState() async {
    final token = await getToken();
    if (token == null) return false;

    try {
      await fetchUserData();
      return true;
    } catch (e) {
      await logout();
      return false;
    }
  }
}
