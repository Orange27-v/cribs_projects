import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cribs_arena/constants.dart';
import 'package:http/http.dart' as http;

class UserRegistrationService {
  final http.Client _client;

  UserRegistrationService({http.Client? client})
      : _client = client ?? http.Client();

  Future<http.Response> register({
    required String email,
    required String firstName,
    required String lastName,
    required String phone,
    required String area,
    required double latitude,
    required double longitude,
    required String password,
    String? fcmToken,
    String? platform,
  }) async {
    final body = <String, dynamic>{
      'first_name': firstName,
      'last_name': lastName,
      'email': email,
      'phone': phone,
      'area': area,
      'latitude': latitude,
      'longitude': longitude,
      'password': password,
      if (fcmToken != null && fcmToken.isNotEmpty) 'fcm_token': fcmToken,
      if (platform != null && platform.isNotEmpty) 'platform': platform,
    };

    try {
      return await _client
          .post(
            Uri.parse('$kUserBaseUrl/register'),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw Exception('Registration request timed out. Please try again.');
    } on SocketException {
      throw Exception(
        'No internet connection. Check your network and try again.',
      );
    }
  }
}
