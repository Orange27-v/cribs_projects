import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cribs_arena/constants.dart';
import 'package:cribs_arena/services/auth_service.dart';
import 'package:http/http.dart' as http;

class ReviewService {
  static const Duration _timeout = Duration(seconds: 15);

  final http.Client _client;
  final AuthService _authService;

  ReviewService({
    http.Client? client,
    AuthService? authService,
  })  : _client = client ?? http.Client(),
        _authService = authService ?? AuthService();

  /// Submits a rating and optional text review to `POST /api/user/agents/{agentId}/reviews`.
  Future<http.Response> submitReview({
    required Object agentId,
    required int rating,
    required String reviewText,
  }) async {
    final token = await _authService.getToken();
    if (token == null || token.isEmpty) {
      throw Exception('Please log in to submit a review.');
    }

    final uri = Uri.parse('$kUserBaseUrl/agents/$agentId/reviews');
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
    final trimmed = reviewText.trim();
    final body = jsonEncode({
      if (rating > 0) 'rating': rating,
      if (trimmed.isNotEmpty) 'review_text': trimmed,
    });

    try {
      return await _client
          .post(uri, headers: headers, body: body)
          .timeout(_timeout);
    } on SocketException {
      throw Exception('No internet connection');
    } on TimeoutException {
      throw Exception('Request timed out. Please try again.');
    } catch (e) {
      throw Exception('Failed to submit review: $e');
    }
  }

  /// Submits an agent report to `POST /api/user/agents/{agentId}/reports`.
  Future<http.Response> submitReport({
    required Object agentId,
    required String issue,
    String? details,
  }) async {
    final token = await _authService.getToken();
    if (token == null || token.isEmpty) {
      throw Exception('Please log in to submit a report.');
    }

    final uri = Uri.parse('$kUserBaseUrl/agents/$agentId/reports');
    final headers = <String, String>{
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
          .post(uri, headers: headers, body: body)
          .timeout(_timeout);
    } on SocketException {
      throw Exception('No internet connection');
    } on TimeoutException {
      throw Exception('Request timed out. Please try again.');
    } catch (e) {
      throw Exception('Failed to submit report: $e');
    }
  }

  Future<List<dynamic>> getAgentReviews(Object agentId) async {
    final uri = Uri.parse('$kBaseUrl/agents/$agentId/reviews');
    final token = await _authService.getToken();
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };

    try {
      final response =
          await _client.get(uri, headers: headers).timeout(_timeout);
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else if (response.statusCode == 404) {
        return [];
      } else {
        throw Exception('Failed to load reviews');
      }
    } on SocketException {
      throw Exception('No internet connection');
    } on TimeoutException {
      throw Exception('Request timeout');
    } catch (e) {
      throw Exception('Failed to load reviews: $e');
    }
  }

  void dispose() {
    _client.close();
  }
}
