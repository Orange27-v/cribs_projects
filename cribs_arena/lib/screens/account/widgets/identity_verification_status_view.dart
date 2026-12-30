import 'dart:async';
import 'dart:convert';

import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/provider/user_provider.dart';
import 'package:cribs_arena/screens/account/widgets/pending_status_widget.dart';
import 'package:cribs_arena/services/auth_service.dart';
import 'package:cribs_arena/services/user_auth_service.dart';
import 'package:cribs_arena/utils/error_handler.dart';
import 'package:cribs_arena/utils/snackbar_helper.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/state_views.dart';
import 'package:flash/flash.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:pusher_channels_flutter/pusher_channels_flutter.dart';

/// Shared real-time + polled status tracker for NIN and BVN verifications.
/// Guards against overlapping polls, infinite polling, missing .env keys,
/// and singleton Pusher lifecycle leaks.
class IdentityVerificationStatusView extends StatefulWidget {
  final String verificationId;
  final String headerTitle;
  final String resultTitle;
  final String pendingMessage;
  final Future<Map<String, dynamic>> Function(String verificationId) fetchStatus;
  final VoidCallback onRetry;
  final VoidCallback? onDisposeResources;
  final bool enableRealtime;

  const IdentityVerificationStatusView({
    super.key,
    required this.verificationId,
    required this.headerTitle,
    required this.resultTitle,
    required this.pendingMessage,
    required this.fetchStatus,
    required this.onRetry,
    this.onDisposeResources,
    this.enableRealtime = true,
  });

  @override
  State<IdentityVerificationStatusView> createState() =>
      _IdentityVerificationStatusViewState();
}

class _IdentityVerificationStatusViewState
    extends State<IdentityVerificationStatusView> {
  static const int _maxPollAttempts = 40; // ~2 minutes max polling window
  static const Duration _pollInterval = Duration(seconds: 3);

  Map<String, dynamic>? _verificationStatus;
  bool _isLoading = true;
  bool _isFetchingStatus = false;
  bool _pollTimedOut = false;
  String? _errorMessage;

  final AuthService _authService = AuthService();
  final UserAuthService _userAuthService = UserAuthService();
  PusherChannelsFlutter? _pusher;
  bool _pusherConnected = false;
  int? _userId;
  int _pollAttempts = 0;
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    _initTracking();
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
    _cleanupPusher();
    widget.onDisposeResources?.call();
    super.dispose();
  }

  Future<void> _cleanupPusher() async {
    if (!_pusherConnected || _pusher == null) return;
    _pusherConnected = false;
    try {
      if (_userId != null) {
        await _pusher!.unsubscribe(channelName: 'private-user.$_userId');
      }
      await _pusher!.disconnect();
    } catch (_) {
      // Safe best-effort cleanup of singleton Pusher client.
    }
  }

  Future<void> _refreshUserProfile() async {
    try {
      final userData = await _userAuthService.fetchUserData();
      if (!mounted) return;
      final data = userData['data'];
      if (data != null) {
        Provider.of<UserProvider>(context, listen: false).setUser(data);
      }
    } catch (_) {
      // Non-critical background sync.
    }
  }

  Future<void> _initTracking() async {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final rawId = userProvider.user?['id'];
    _userId = rawId == null ? null : int.tryParse(rawId.toString());

    await _fetchStatus();
    if (!mounted) return;

    if (_verificationStatus == null ||
        _verificationStatus?['status'] == 'pending') {
      _startPolling();
      if (widget.enableRealtime && _userId != null) {
        _initPusherConnection();
      }
    }
  }

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollAttempts = 0;
    _pollTimedOut = false;

    _pollingTimer = Timer.periodic(_pollInterval, (timer) async {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_verificationStatus != null &&
          _verificationStatus?['status'] != 'pending') {
        timer.cancel();
        return;
      }

      if (_pollAttempts >= _maxPollAttempts) {
        timer.cancel();
        if (mounted) {
          setState(() => _pollTimedOut = true);
        }
        return;
      }

      _pollAttempts++;
      await _fetchStatus();
    });
  }

  Future<void> _initPusherConnection() async {
    if (!dotenv.isInitialized) return;
    final pusherKey = dotenv.env['PUSHER_APP_KEY'];
    final pusherCluster = dotenv.env['PUSHER_APP_CLUSTER'];
    final appUrl = dotenv.env['APP_URL'];
    if (pusherKey == null ||
        pusherKey.isEmpty ||
        pusherCluster == null ||
        pusherCluster.isEmpty ||
        appUrl == null ||
        appUrl.isEmpty) {
      return;
    }

    try {
      final pusher = PusherChannelsFlutter.getInstance();
      _pusher = pusher;
      await pusher.init(
        apiKey: pusherKey,
        cluster: pusherCluster,
        onAuthorizer:
            (String channelName, String socketId, dynamic options) async {
          final token = await _authService.getToken();
          final response = await http.post(
            Uri.parse('$appUrl/broadcasting/auth'),
            headers: {
              'Content-Type': 'application/x-www-form-urlencoded',
              if (token != null) 'Authorization': 'Bearer $token',
            },
            body: {
              'socket_id': socketId,
              'channel_name': channelName,
            },
          );
          if (response.statusCode == 200) {
            return jsonDecode(response.body);
          }
          throw Exception('Failed to authorize Pusher: ${response.statusCode}');
        },
      );

      await pusher.subscribe(
        channelName: 'private-user.$_userId',
        onEvent: (event) {
          if (!mounted || event.eventName != 'verification.updated') return;
          if (event.data == null) return;
          try {
            final dynamic decoded = event.data is String
                ? jsonDecode(event.data as String)
                : event.data;
            final verification =
                decoded is Map ? decoded['verification'] : null;
            if (verification is Map &&
                verification['verification_id'] == widget.verificationId) {
              _applyStatus(Map<String, dynamic>.from(verification));
            }
          } catch (_) {
            // Ignore malformed real-time event; polling remains active.
          }
        },
      );

      await pusher.connect();
      _pusherConnected = true;
    } catch (_) {
      // Polling continues seamlessly if real-time socket fails.
    }
  }

  void _applyStatus(Map<String, dynamic> statusPayload) {
    if (!mounted) return;
    setState(() {
      _verificationStatus = statusPayload;
      _isLoading = false;
      _errorMessage = null;
      _pollTimedOut = false;
    });

    final status = statusPayload['status']?.toString() ?? 'pending';
    if (status != 'pending') {
      _pollingTimer?.cancel();
      _cleanupPusher();
      if (status == 'verified') {
        _refreshUserProfile();
      }
    }
  }

  Future<void> _fetchStatus({bool manual = false}) async {
    if (_isFetchingStatus || !mounted) return;
    _isFetchingStatus = true;

    if (manual) {
      setState(() {
        _isLoading = _verificationStatus == null;
        _errorMessage = null;
        _pollTimedOut = false;
      });
    }

    try {
      final status = await widget.fetchStatus(widget.verificationId);
      _applyStatus(status);
    } catch (e) {
      if (!mounted) return;
      final friendly = ErrorHandler.getErrorMessage(e);
      setState(() {
        _errorMessage = friendly;
        _isLoading = false;
      });
      if (manual) {
        SnackbarHelper.showError(context, friendly,
            position: FlashPosition.bottom);
      }
    } finally {
      _isFetchingStatus = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          AppHeaderBar(title: widget.headerTitle),
          Expanded(
            child: Padding(
              padding: AppDimens.adaptiveScreenInsets(context),
              child: _buildContent(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return PendingStatusWidget(message: widget.pendingMessage);
    }

    if (_errorMessage != null && _verificationStatus == null) {
      return ErrorStateView(
        message: _errorMessage!,
        onRetry: () {
          _fetchStatus(manual: true);
          _startPolling();
        },
      );
    }

    if (_pollTimedOut && _verificationStatus?['status'] == 'pending') {
      return ErrorStateView(
        message:
            'Verification is taking longer than expected. Tap below to check again.',
        onRetry: () {
          _startPolling();
          _fetchStatus(manual: true);
        },
      );
    }

    final payload = _verificationStatus ?? const <String, dynamic>{};
    final status = payload['status']?.toString() ?? 'pending';
    final message =
        payload['message']?.toString() ?? widget.pendingMessage;

    if (status == 'pending') {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          PendingStatusWidget(message: message),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () => _fetchStatus(manual: true),
            child: const Text('Refresh Status'),
          ),
        ],
      );
    }

    return VerificationResultCard(
      title: widget.resultTitle,
      status: status,
      message: message,
      onRetry: widget.onRetry,
    );
  }
}
