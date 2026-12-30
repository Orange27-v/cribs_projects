import 'dart:convert';

import 'package:cribs_agents/constants.dart';
import 'package:http/http.dart' as http;

import 'token_storage_service.dart';

/// Service for fetching agent reviews, reports, and submitting safety reports.
class AgentReviewService {
  static final String baseUrl = kAgentBaseUrl;
  static final TokenStorageService _tokenService = TokenStorageService();
  static const Duration _timeout = Duration(seconds: 20);

  /// Fetch reviews and reports for the authenticated agent.
  static Future<Map<String, dynamic>> getMyReviews() async {
    try {
      final token = await _tokenService.getToken();
      if (token == null || token.isEmpty) {
        return {
          'success': false,
          'error': 'No authentication token found',
          'sessionExpired': true,
        };
      }

      final headers = {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      };

      final response = await http
          .get(Uri.parse('$baseUrl/reviews'), headers: headers)
          .timeout(_timeout);

      if (response.statusCode == 401) {
        return {
          'success': false,
          'error': 'Session expired',
          'sessionExpired': true,
        };
      }

      if (response.statusCode != 200) {
        return {
          'success': false,
          'error': 'Failed to fetch reviews (${response.statusCode})',
        };
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic> || decoded['status'] != 'success') {
        final msg = (decoded is Map<String, dynamic>)
            ? decoded['message']?.toString()
            : null;
        return {
          'success': false,
          'error': msg ?? 'Failed to fetch reviews',
        };
      }

      final rawData = Map<String, dynamic>.from(
        (decoded['data'] as Map?) ?? const {},
      );

      // Backwards-compatible fallback: if `/reviews` did not include reports yet,
      // try `/reports` safely without failing the reviews payload if 404.
      if (!rawData.containsKey('received_reports') &&
          !rawData.containsKey('submitted_reports')) {
        try {
          final reportsRes = await http
              .get(Uri.parse('$baseUrl/reports'), headers: headers)
              .timeout(const Duration(seconds: 10));
          if (reportsRes.statusCode == 200) {
            final reportsJson = jsonDecode(reportsRes.body);
            if (reportsJson is Map<String, dynamic> &&
                reportsJson['data'] is Map) {
              final reportData = reportsJson['data'] as Map;
              rawData['received_reports'] =
                  reportData['received_reports'] ?? const [];
              rawData['submitted_reports'] =
                  reportData['submitted_reports'] ?? const [];
            }
          }
        } catch (_) {}
      }

      return {
        'success': true,
        'data': AgentReviewData.fromJson(rawData),
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'Network error: $e',
      };
    }
  }

  /// Submits a safety report against a client or interaction via `POST /api/agent/reports`.
  static Future<String> submitReport({
    String? reportedUserId,
    required String issue,
    String? details,
  }) async {
    final token = await _tokenService.getToken();
    if (token == null || token.isEmpty) {
      throw Exception('Please sign in again to submit a report.');
    }

    final parsedReportedId = int.tryParse(
      (reportedUserId ?? '').replaceAll(RegExp(r'\D'), ''),
    );

    final response = await http
        .post(
          Uri.parse('$baseUrl/reports'),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            if (parsedReportedId != null) 'reported_user_id': parsedReportedId,
            'issue': issue.trim(),
            if (details != null && details.trim().isNotEmpty)
              'details': details.trim(),
          }),
        )
        .timeout(const Duration(seconds: 15));

    Map<String, dynamic> body = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        body = decoded;
      }
    } catch (_) {}

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body['message']?.toString() ??
          'Report submitted. Our team will review it.';
    }

    throw Exception(
      body['message']?.toString() ??
          'Could not submit report (${response.statusCode}).',
    );
  }
}

/// Model class for agent review and report summary data.
class AgentReviewData {
  final List<Review> reviews;
  final List<AgentSafetyReport> receivedReports;
  final List<AgentSafetyReport> submittedReports;
  final Map<String, int> ratingBreakdown;
  final String averageRating;
  final int totalReviews;
  final String agentName;
  final String? agentImage;
  final String agentLocation;

  AgentReviewData({
    required this.reviews,
    this.receivedReports = const [],
    this.submittedReports = const [],
    required this.ratingBreakdown,
    required this.averageRating,
    required this.totalReviews,
    required this.agentName,
    this.agentImage,
    required this.agentLocation,
  });

  List<AgentSafetyReport> get allReports => [
        ...receivedReports,
        ...submittedReports,
      ]..sort((a, b) {
          final da = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final db = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return db.compareTo(da);
        });

  factory AgentReviewData.fromJson(Map<String, dynamic> json) {
    final reviewsList = (json['reviews'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(Review.fromJson)
        .toList();

    final receivedList = (json['received_reports'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((r) => AgentSafetyReport.fromJson(r, fallbackDirection: 'received'))
        .toList();

    final submittedList = (json['submitted_reports'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((r) => AgentSafetyReport.fromJson(r, fallbackDirection: 'submitted'))
        .toList();

    final ratingMap = <String, int>{};
    final breakdown = json['rating_breakdown'];
    if (breakdown is Map) {
      breakdown.forEach((key, value) {
        ratingMap[key.toString()] =
            (value is int) ? value : int.tryParse(value.toString()) ?? 0;
      });
    }

    return AgentReviewData(
      reviews: reviewsList,
      receivedReports: receivedList,
      submittedReports: submittedList,
      ratingBreakdown: ratingMap,
      averageRating: json['average_rating']?.toString() ?? '0.0',
      totalReviews: (json['total_reviews'] is int)
          ? json['total_reviews'] as int
          : int.tryParse(json['total_reviews']?.toString() ?? '0') ?? 0,
      agentName: json['agent_name']?.toString() ?? '',
      agentImage: json['agent_image']?.toString(),
      agentLocation: json['agent_location']?.toString() ?? '',
    );
  }
}

/// Model class for individual client review.
class Review {
  final int id;
  final String reviewerName;
  final String? reviewerImage;
  final String? reviewText;
  final int rating;
  final DateTime? createdAt;

  Review({
    required this.id,
    required this.reviewerName,
    this.reviewerImage,
    this.reviewText,
    required this.rating,
    this.createdAt,
  });

  factory Review.fromJson(Map<String, dynamic> json) {
    return Review(
      id: (json['id'] is int)
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      reviewerName: json['reviewer_name']?.toString() ?? 'Anonymous',
      reviewerImage: json['reviewer_image']?.toString(),
      reviewText: json['review_text']?.toString(),
      rating: (json['rating'] is int)
          ? json['rating'] as int
          : int.tryParse(json['rating']?.toString() ?? '0') ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}

/// Model class for safety reports received against or submitted by an agent.
class AgentSafetyReport {
  final int id;
  final String direction; // 'received' or 'submitted'
  final String counterpartyName;
  final String? counterpartyImage;
  final String issue;
  final String? details;
  final String status;
  final DateTime? createdAt;

  const AgentSafetyReport({
    required this.id,
    required this.direction,
    required this.counterpartyName,
    this.counterpartyImage,
    required this.issue,
    this.details,
    required this.status,
    this.createdAt,
  });

  bool get isReceived => direction.toLowerCase() == 'received';

  factory AgentSafetyReport.fromJson(
    Map<String, dynamic> json, {
    String fallbackDirection = 'received',
  }) {
    return AgentSafetyReport(
      id: (json['id'] is int)
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      direction: (json['direction']?.toString() ?? fallbackDirection).toLowerCase(),
      counterpartyName: json['counterparty_name']?.toString() ?? 'Client',
      counterpartyImage: json['counterparty_image']?.toString(),
      issue: json['issue']?.toString() ?? 'Safety Report',
      details: json['details']?.toString(),
      status: (json['status']?.toString() ?? 'pending').toLowerCase(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}
