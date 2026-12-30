import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cribs_agents/constants.dart';
import 'package:cribs_agents/models/agent_plan.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum _VerificationOutcome {
  verified,
  rejected,
  transientError,
}

class _VerificationResponse {
  final _VerificationOutcome outcome;
  final String? message;
  final int? statusCode;

  const _VerificationResponse({
    required this.outcome,
    this.message,
    this.statusCode,
  });
}

class PlanService {
  static const Duration _requestTimeout = Duration(seconds: 20);
  static const Set<String> _productIds = {
    'cribs_agent_basic',
    'cribs_agent_standard',
    'cribs_agent_premium',
  };

  // Static broadcast streams for subscription & purchase state across screens.
  static final StreamController<Map<String, dynamic>?> _subscriptionController =
      StreamController<Map<String, dynamic>?>.broadcast();
  static final StreamController<PurchaseResult> _purchaseResultController =
      StreamController<PurchaseResult>.broadcast();

  static Timer? _monitorTimer;
  static Map<String, dynamic>? _cachedSubscription;
  static final InAppPurchase _inAppPurchase = InAppPurchase.instance;
  static List<ProductDetails> _products = [];
  static StreamSubscription<List<PurchaseDetails>>? _purchaseSubscription;

  static bool verboseLogging = true;

  static Timer? _heartbeatTimer;
  static int _heartbeatCount = 0;

  // Retryable initialization state: resets on error/unavailable store so later retries recover.
  static Future<void>? _initializingFuture;
  static bool _isStoreAvailable = false;
  static final Set<String> _inFlightPurchaseKeys = <String>{};

  /// Map Google Product IDs to internal Plan Names.
  static const Map<String, String> productMappings = {
    'cribs_agent_basic': 'Starter',
    'cribs_agent_standard': 'Standard',
    'cribs_agent_premium': 'Premium',
  };

  static void _log(String message, {bool isVerbose = false, Object? error}) {
    if (isVerbose && !verboseLogging) return;
    final timestamp =
        DateTime.now().toIso8601String().split('T').last.substring(0, 12);
    debugPrint('[$timestamp] PlanService: $message');
    if (error != null) {
      debugPrint('[$timestamp] PlanService: ERROR DETAILS: $error');
    }
  }

  static Stream<Map<String, dynamic>?> get subscriptionStream =>
      _subscriptionController.stream;

  static Stream<PurchaseResult> get purchaseResultStream =>
      _purchaseResultController.stream;

  static void notifySubscriptionChange(Map<String, dynamic>? subscription) {
    _cachedSubscription = subscription;
    if (!_subscriptionController.isClosed) {
      _subscriptionController.add(subscription);
    }
    _checkAndStartMonitoring();
  }

  static void _checkAndStartMonitoring() {
    _monitorTimer?.cancel();

    final status = _cachedSubscription?['status']?.toString().toLowerCase();
    if (_cachedSubscription != null && status == 'active') {
      _monitorTimer = Timer.periodic(const Duration(minutes: 1), (_) {
        _validateSubscription();
      });
    }
  }

  static void _validateSubscription() {
    if (_cachedSubscription == null) {
      _monitorTimer?.cancel();
      return;
    }

    final endDateStr = _cachedSubscription!['end_date']?.toString();
    if (endDateStr == null || endDateStr.isEmpty) return;

    try {
      final endDate = DateTime.parse(endDateStr);
      if (DateTime.now().isAfter(endDate)) {
        _log('Subscription expired during local monitoring');
        notifySubscriptionChange(null);
      }
    } catch (e) {
      _log('Error parsing date in monitor', error: e);
    }
  }

  /// Cancels active timers and stream listeners without breaking static singletons.
  static void dispose() {
    stopHeartbeat();
    _monitorTimer?.cancel();
    _monitorTimer = null;
    _purchaseSubscription?.cancel();
    _purchaseSubscription = null;
    _initializingFuture = null;
    _isStoreAvailable = false;
    _inFlightPurchaseKeys.clear();
  }

  /// Resolves Google Play product ID case-insensitively from plan name.
  static String? resolveProductId(String planName) {
    final normalized = planName.trim().toLowerCase();
    if (normalized == 'basic' || normalized == 'starter') {
      return 'cribs_agent_basic';
    }
    for (final entry in productMappings.entries) {
      if (entry.value.toLowerCase() == normalized) {
        return entry.key;
      }
    }
    return null;
  }

  String _purchaseKey(PurchaseDetails details) {
    final purchaseId = details.purchaseID ?? '';
    if (purchaseId.isNotEmpty) return '${details.productID}:$purchaseId';
    return '${details.productID}:${details.verificationData.serverVerificationData}';
  }

  /// Restore past purchases from Google Play.
  Future<void> restorePurchases() async {
    _log('Initiating Restore Purchases...');
    if (kIsWeb || !Platform.isAndroid) {
      throw Exception(
        'Google Play subscription restore is only available on Android devices.',
      );
    }

    try {
      await initializeInAppPurchase();
      if (!_isStoreAvailable) {
        throw Exception(
          'Google Play Store is unavailable on this device. Please ensure you are signed in with your Google account.',
        );
      }
      await _inAppPurchase.restorePurchases();
      _log('Restore Purchases request sent to Google Play');
    } catch (e) {
      _log('Restore Purchases failed', error: e);
      rethrow;
    }
  }

  /// Initialize In-App Purchases and load products (safe to retry if earlier attempt failed).
  Future<void> initializeInAppPurchase() {
    if (_isStoreAvailable &&
        _products.isNotEmpty &&
        _purchaseSubscription != null) {
      return Future.value();
    }
    _initializingFuture ??= _performInitialize().catchError((Object error) {
      _initializingFuture = null;
      throw error;
    });
    return _initializingFuture!;
  }

  Future<void> _performInitialize() async {
    _log('Initializing In-App Purchase...');

    try {
      final bool available = await _inAppPurchase.isAvailable();
      if (!available) {
        _log('Google Play Store NOT available on this device');
        _isStoreAvailable = false;
        _initializingFuture = null;
        return;
      }

      _isStoreAvailable = true;

      _purchaseSubscription ??= _inAppPurchase.purchaseStream.listen(
        (List<PurchaseDetails> purchaseDetailsList) {
          _log(
            'Received purchase updates: ${purchaseDetailsList.length} items',
            isVerbose: true,
          );
          _handlePurchaseUpdates(purchaseDetailsList);
        },
        onDone: () {
          _log('Purchase stream closed');
          _purchaseSubscription = null;
        },
        onError: (Object error) => _log('Purchase stream error', error: error),
      );

      final ProductDetailsResponse response =
          await _inAppPurchase.queryProductDetails(_productIds);

      if (response.error != null) {
        _log('Query product details error', error: response.error);
      }
      if (response.notFoundIDs.isNotEmpty) {
        _log('Unrecognized Play product IDs: ${response.notFoundIDs}');
      }

      _products = response.productDetails;
      _log('Successfully loaded ${_products.length} products');
      if (_products.isEmpty) {
        // Allow retry on subsequent buy/restore calls if Play returned empty list transiently.
        _initializingFuture = null;
      }
    } catch (e) {
      _isStoreAvailable = false;
      _initializingFuture = null;
      _log('Critical error during IAP initialization', error: e);
    }
  }

  /// Initiate a Google Play purchase.
  Future<void> buySubscription(AgentPlan plan) async {
    await initializeInAppPurchase();

    if (!_isStoreAvailable) {
      throw Exception('Google Play Store is not available on this device.');
    }

    final productId = resolveProductId(plan.name);
    if (productId == null || productId.isEmpty) {
      throw Exception('Product ID not found for plan: ${plan.name}');
    }

    if (_products.isEmpty) {
      final refreshed = await _inAppPurchase.queryProductDetails(_productIds);
      _products = refreshed.productDetails;
    }

    final product = _products.firstWhere(
      (p) => p.id == productId,
      orElse: () => throw Exception(
        'Subscription product "$productId" is not configured in Google Play Console.',
      ),
    );

    final PurchaseParam purchaseParam = PurchaseParam(productDetails: product);
    await _inAppPurchase.buyNonConsumable(purchaseParam: purchaseParam);
  }

  Future<void> _handlePurchaseUpdates(
    List<PurchaseDetails> purchaseDetailsList,
  ) async {
    for (final purchaseDetails in purchaseDetailsList) {
      _log(
        'Processing update for ${purchaseDetails.productID} '
        '(status=${purchaseDetails.status}, id=${purchaseDetails.purchaseID})',
        isVerbose: true,
      );

      if (purchaseDetails.status == PurchaseStatus.pending) {
        _purchaseResultController.add(PurchaseResult(
          status: PurchaseStatus.pending,
          details: purchaseDetails,
          message: 'Payment is being processed by Google Play...',
        ));
        continue;
      }

      if (purchaseDetails.status == PurchaseStatus.purchased ||
          purchaseDetails.status == PurchaseStatus.restored) {
        final key = _purchaseKey(purchaseDetails);
        if (_inFlightPurchaseKeys.contains(key)) {
          _log('Skipping duplicate in-flight verification for $key');
          continue;
        }
        _inFlightPurchaseKeys.add(key);

        try {
          _purchaseResultController.add(PurchaseResult(
            status: purchaseDetails.status,
            details: purchaseDetails,
            isAcknowledged: false,
            message: 'Verifying with server...',
          ));

          final verification = await _verifyPurchaseWithBackend(purchaseDetails);

          if (verification.outcome == _VerificationOutcome.verified) {
            stopHeartbeat();
            if (purchaseDetails.pendingCompletePurchase) {
              await _inAppPurchase.completePurchase(purchaseDetails);
            }

            _purchaseResultController.add(PurchaseResult(
              status: purchaseDetails.status,
              details: purchaseDetails,
              isAcknowledged: true,
              message: purchaseDetails.status == PurchaseStatus.restored
                  ? 'Subscription restored successfully!'
                  : 'Subscription activated successfully!',
            ));

            await getCurrentSubscription();
          } else if (verification.outcome == _VerificationOutcome.rejected) {
            stopHeartbeat();
            // Acknowledge/consume permanently invalid or expired Play tokens so they stop replaying.
            final code = verification.statusCode ?? 400;
            if (purchaseDetails.pendingCompletePurchase &&
                (code == 400 || code == 404 || code == 422)) {
              await _inAppPurchase.completePurchase(purchaseDetails);
            }

            _purchaseResultController.add(PurchaseResult(
              status: PurchaseStatus.error,
              details: purchaseDetails,
              isAcknowledged: false,
              message: verification.message ??
                  'Could not verify this Google Play subscription.',
            ));
          } else {
            startVerificationRetry(purchaseDetails);
            _purchaseResultController.add(PurchaseResult(
              status: purchaseDetails.status,
              details: purchaseDetails,
              isAcknowledged: false,
              message: 'Server verification in progress...',
            ));
          }
        } finally {
          _inFlightPurchaseKeys.remove(key);
        }
      } else if (purchaseDetails.status == PurchaseStatus.error) {
        stopHeartbeat();
        _purchaseResultController.add(PurchaseResult(
          status: PurchaseStatus.error,
          details: purchaseDetails,
          message: purchaseDetails.error?.message ?? 'Purchase failed',
        ));

        if (purchaseDetails.pendingCompletePurchase) {
          await _inAppPurchase.completePurchase(purchaseDetails);
        }
      } else if (purchaseDetails.status == PurchaseStatus.canceled) {
        stopHeartbeat();
        _purchaseResultController.add(PurchaseResult(
          status: PurchaseStatus.canceled,
          details: purchaseDetails,
          message: 'Purchase was cancelled',
        ));

        if (purchaseDetails.pendingCompletePurchase) {
          await _inAppPurchase.completePurchase(purchaseDetails);
        }
      }
    }
  }

  /// Retries transient backend verification failures every 10 seconds up to 6 times.
  static void startVerificationRetry(PurchaseDetails purchaseDetails) {
    stopHeartbeat();
    _heartbeatCount = 0;

    _log('Starting verification retry heartbeat...');

    _heartbeatTimer = Timer.periodic(const Duration(seconds: 10), (timer) async {
      _heartbeatCount++;
      _log('Heartbeat #$_heartbeatCount - Retrying verification...');

      if (_heartbeatCount > 6) {
        _log('Heartbeat timeout - stopping retries');
        stopHeartbeat();
        _purchaseResultController.add(PurchaseResult(
          status: PurchaseStatus.error,
          details: purchaseDetails,
          message:
              'Server verification timed out. Please check your connection or use Restore Past Subscription.',
        ));
        return;
      }

      try {
        final service = PlanService();
        final verification =
            await service._verifyPurchaseWithBackend(purchaseDetails);

        if (verification.outcome == _VerificationOutcome.verified) {
          stopHeartbeat();
          if (purchaseDetails.pendingCompletePurchase) {
            await _inAppPurchase.completePurchase(purchaseDetails);
          }

          _purchaseResultController.add(PurchaseResult(
            status: purchaseDetails.status,
            details: purchaseDetails,
            isAcknowledged: true,
            message: purchaseDetails.status == PurchaseStatus.restored
                ? 'Subscription restored successfully!'
                : 'Subscription activated successfully!',
          ));

          await service.getCurrentSubscription();
        } else if (verification.outcome == _VerificationOutcome.rejected) {
          stopHeartbeat();
          _purchaseResultController.add(PurchaseResult(
            status: PurchaseStatus.error,
            details: purchaseDetails,
            message: verification.message ??
                'Could not verify this Google Play subscription.',
          ));
        }
      } catch (e) {
        _log('Heartbeat error', error: e);
      }
    });
  }

  static void stopHeartbeat() {
    if (_heartbeatTimer != null) {
      _heartbeatTimer!.cancel();
      _heartbeatTimer = null;
      _heartbeatCount = 0;
      _log('Heartbeat stopped');
    }
  }

  Future<_VerificationResponse> _verifyPurchaseWithBackend(
    PurchaseDetails purchaseDetails,
  ) async {
    _log(
      'Attempting server verification for: ${purchaseDetails.purchaseID}',
      isVerbose: true,
    );

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    if (token == null || token.isEmpty) {
      return const _VerificationResponse(
        outcome: _VerificationOutcome.rejected,
        statusCode: 401,
        message: 'Session expired. Please sign in again and tap Restore.',
      );
    }

    try {
      final response = await http
          .post(
            Uri.parse('$kAgentBaseUrl/subscription/verify-google'),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'purchaseToken':
                  purchaseDetails.verificationData.serverVerificationData,
              'productId': purchaseDetails.productID,
            }),
          )
          .timeout(const Duration(seconds: 15));

      _log('Verification Status: ${response.statusCode}', isVerbose: true);

      Map<String, dynamic> data = {};
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          data = decoded;
        }
      } catch (_) {}

      final message = data['message']?.toString();

      if (response.statusCode == 200 && data['success'] == true) {
        return _VerificationResponse(
          outcome: _VerificationOutcome.verified,
          message: message,
          statusCode: response.statusCode,
        );
      }

      // Treat 4xx rejections (expired, wrong account, invalid product, 409 linked elsewhere)
      // as immediate rejections rather than looping in heartbeat retries, except 402 pending.
      if (response.statusCode >= 400 &&
          response.statusCode < 500 &&
          response.statusCode != 402 &&
          response.statusCode != 408 &&
          response.statusCode != 429) {
        return _VerificationResponse(
          outcome: _VerificationOutcome.rejected,
          message: message,
          statusCode: response.statusCode,
        );
      }

      return _VerificationResponse(
        outcome: _VerificationOutcome.transientError,
        message: message,
        statusCode: response.statusCode,
      );
    } catch (e) {
      _log('Network verification error', error: e);
      return const _VerificationResponse(
        outcome: _VerificationOutcome.transientError,
      );
    }
  }

  Future<Map<String, dynamic>?> getCurrentSubscription() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    if (token == null || token.isEmpty) return null;

    try {
      final response = await http.get(
        Uri.parse('$kAgentBaseUrl/subscription/current'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      ).timeout(_requestTimeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is Map<String, dynamic>) {
          if (data['success'] == true && data['data'] is Map<String, dynamic>) {
            final subData = Map<String, dynamic>.from(data['data'] as Map);
            notifySubscriptionChange(subData);
            return subData;
          }
          notifySubscriptionChange(null);
          return null;
        }
      }
      return null;
    } catch (e) {
      debugPrint('getCurrentSubscription error: $e');
      return null;
    }
  }

  Future<List<AgentPlan>> fetchPlans() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final response = await http.get(
      Uri.parse('$kAgentBaseUrl/plans'),
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    ).timeout(_requestTimeout);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data is Map<String, dynamic> && data['success'] == true) {
        final List<dynamic> plansJson = data['data'] as List<dynamic>;
        return plansJson
            .map((json) => AgentPlan.fromJson(json as Map<String, dynamic>))
            .toList();
      }
    }
    throw Exception('Failed to load plans');
  }

  Future<List<Map<String, dynamic>>> getSubscriptionHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');

    try {
      final response = await http.get(
        Uri.parse('$kAgentBaseUrl/subscription/history'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      ).timeout(_requestTimeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is Map<String, dynamic> && data['success'] == true) {
          return List<Map<String, dynamic>>.from(data['data'] as List);
        }
      }
      return [];
    } catch (e) {
      debugPrint('getSubscriptionHistory error: $e');
      return [];
    }
  }

  Future<void> verifySubscription(String reference) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');

    final response = await http
        .post(
          Uri.parse('$kAgentBaseUrl/subscription/verify'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({'reference': reference}),
        )
        .timeout(_requestTimeout);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data is Map<String, dynamic> && data['success'] == true) {
        await getCurrentSubscription();
        return;
      }
      throw Exception(
        (data is Map<String, dynamic> ? data['message'] : null)?.toString() ??
            'Verification failed.',
      );
    }
    throw Exception('Verification failed (${response.statusCode}).');
  }

  /// Initializes a Paystack subscription payment session for iOS & cross-platform fallback.
  Future<Map<String, String>> initializePaystackSubscription(int planId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');

    final response = await http
        .post(
          Uri.parse('$kAgentBaseUrl/subscription/initialize'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({'plan_id': planId}),
        )
        .timeout(_requestTimeout);

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        data['success'] == true) {
      final payload = data['data'] as Map<String, dynamic>;
      return {
        'authorization_url': payload['authorization_url']?.toString() ?? '',
        'reference': payload['reference']?.toString() ?? '',
      };
    }
    throw Exception(
      data['message']?.toString() ?? 'Could not initialize subscription payment.',
    );
  }

  /// Pays for a subscription plan using the agent's available wallet balance.
  Future<void> subscribeWithWallet(int planId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');

    final response = await http
        .post(
          Uri.parse('$kAgentBaseUrl/subscription/wallet-pay'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({'plan_id': planId}),
        )
        .timeout(_requestTimeout);

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        data['success'] == true) {
      await getCurrentSubscription();
      return;
    }
    throw Exception(
      data['message']?.toString() ?? 'Wallet subscription payment failed.',
    );
  }

  Future<double> fetchPlatformFee() async {
    try {
      final response = await http.get(
        Uri.parse('$kBaseUrl/general/platform-fee'),
        headers: {'Accept': 'application/json'},
      ).timeout(_requestTimeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is Map<String, dynamic> && data['success'] == true) {
          return (data['data']['platform_fee'] as num).toDouble();
        }
      }
      return 300.0;
    } catch (e) {
      debugPrint('Error fetching platform fee: $e');
      return 300.0;
    }
  }
}

class PurchaseResult {
  final PurchaseStatus status;
  final PurchaseDetails? details;
  final String? message;
  final bool isAcknowledged;

  PurchaseResult({
    required this.status,
    this.details,
    this.message,
    this.isAcknowledged = false,
  });
}
