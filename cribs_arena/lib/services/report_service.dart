import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cribs_arena/constants.dart';
import 'package:cribs_arena/services/user_auth_service.dart';
import 'package:http/http.dart' as http;

class ReportService {
  static const Duration _timeout = Duration(seconds: 15);

  final http.Client _client;
  final UserAuthService _authService;

  ReportService({
    http.Client? client,
    UserAuthService? authService,
  })  : _client = client ?? http.Client(),
        _authService = authService ?? UserAuthService();

  /// Submits a moderation report against an agent via the authenticated user endpoint
  /// (`POST /api/user/agents/{agentId}/reports` -> `ReviewController@storeReport`).
  Future<http.Response> submitReport({
    required Object agentId,
    required String issue,
    String? details,
  }) async {
    final token = await _authService.getToken();
    if (token == null || token.isEmpty) {
      throw Exception('Please log in to submit a report.');
    }

    final url = Uri.parse('$kUserBaseUrl/agents/$agentId/reports');
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
    final trimmedDetails = details?.trim();
    final body = jsonEncode({
      'issue': issue.trim(),
      if (trimmedDetails != null && trimmedDetails.isNotEmpty)
        'details': trimmedDetails,
    });

    try {
      return await _client
          .post(url, headers: headers, body: body)
          .timeout(_timeout);
    } on SocketException {
      throw Exception('No internet connection');
    } on TimeoutException {
      throw Exception('Request timed out. Please try again.');
    } catch (e) {
      throw Exception('Failed to submit report: $e');
    }
  }

  void dispose() {
    _client.close();
  }
}
