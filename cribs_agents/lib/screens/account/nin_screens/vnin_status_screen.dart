import 'dart:async';
import 'dart:convert';

import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/provider/agent_provider.dart';
import 'package:cribs_agents/screens/account/widgets/pending_status_widget.dart';
import 'package:cribs_agents/screens/account/widgets/vnin_status_widget.dart';
import 'package:cribs_agents/services/auth_service.dart';
import 'package:cribs_agents/services/vnin_service.dart';
import 'package:cribs_agents/utils/snackbar_helper.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/state_views.dart';
import 'package:flash/flash.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:pusher_channels_flutter/pusher_channels_flutter.dart';

class VninStatusScreen extends StatefulWidget {
  final String verificationId;

  const VninStatusScreen({super.key, required this.verificationId});

  @override
  State<VninStatusScreen> createState() => _VninStatusScreenState();
}

class _VninStatusScreenState extends State<VninStatusScreen> {
  static const int _maxPollAttempts = 20;

  final PusherChannelsFlutter _pusher = PusherChannelsFlutter.getInstance();
  final AuthService _authService = AuthService();

  Map<String, dynamic>? _verificationStatus;
  bool _isLoading = true;
  String? _errorMessage;
  int? _agentId;
  Timer? _pollingTimer;
  int _pollAttempts = 0;

  @override
  void initState() {
    super.initState();
    _initPusher();
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    if (_agentId != null) {
      _pusher.unsubscribe(channelName: 'private-agent.$_agentId');
    }
    _pusher.disconnect();
    super.dispose();
  }

  Future<void> _initPusher() async {
    final agentProvider = context.read<AgentProvider>();
    _agentId = agentProvider.agent?.id;

    if (_agentId == null) {
      if (mounted) {
        SnackbarHelper.showError(
          context,
          'Agent not logged in. Cannot listen for updates.',
          position: FlashPosition.bottom,
        );
        setState(() {
          _isLoading = false;
          _errorMessage = 'Agent not logged in.';
        });
      }
      return;
    }

    await _fetchInitialStatus();
    _startPolling();
    _initPusherConnection();
  }

  void _startPolling() {
    _pollAttempts = 0;
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_pollAttempts >= _maxPollAttempts) {
        timer.cancel();
        if (mounted &&
            (_verificationStatus == null ||
                _verificationStatus?['status'] == 'pending')) {
          setState(() {
            _isLoading = false;
            _errorMessage =
                'Verification is taking longer than expected. Tap Try Again to refresh status.';
          });
        }
        return;
      }

      if (_verificationStatus == null ||
          _verificationStatus?['status'] == 'pending') {
        _pollAttempts++;
        await _fetchInitialStatus();
      } else {
        timer.cancel();
      }
    });
  }

  Future<void> _initPusherConnection() async {
    try {
      final apiKey =
          dotenv.isInitialized ? dotenv.maybeGet('PUSHER_APP_KEY') : null;
      final cluster =
          dotenv.isInitialized ? dotenv.maybeGet('PUSHER_APP_CLUSTER') : null;
      final appUrl = dotenv.isInitialized ? dotenv.maybeGet('APP_URL') : null;
      if (apiKey == null ||
          apiKey.isEmpty ||
          cluster == null ||
          cluster.isEmpty ||
          appUrl == null ||
          appUrl.isEmpty) {
        return;
      }

      await _pusher.init(
        apiKey: apiKey,
        cluster: cluster,
        onAuthorizer:
            (String channelName, String socketId, dynamic options) async {
          final token = await _authService.getToken();
          final response = await http.post(
            Uri.parse('$appUrl/broadcasting/auth'),
            headers: {
              'Content-Type': 'application/x-www-form-urlencoded',
              'Authorization': 'Bearer $token',
            },
            body: {
              'socket_id': socketId,
              'channel_name': channelName,
            },
          );
          if (response.statusCode == 200) {
            return jsonDecode(response.body);
          }
          throw Exception('Failed to authorize: ${response.statusCode}');
        },
        onConnectionStateChange: (_, __) {},
        onError: (message, _, __) =>
            debugPrint('Pusher connection error: $message'),
      );

      await _pusher.subscribe(
        channelName: 'private-agent.$_agentId',
        onEvent: (event) {
          if (event.eventName == 'verification.updated' && event.data != null) {
            final dynamic decodedData =
                event.data is String ? jsonDecode(event.data) : event.data;
            final verification = decodedData['verification'];
            if (verification != null &&
                verification['verification_id'] == widget.verificationId &&
                mounted) {
              setState(() {
                _verificationStatus = verification;
                _isLoading = false;
                _errorMessage = null;
              });
              _pollingTimer?.cancel();
              if (verification['status'] != 'pending') {
                _pusher.unsubscribe(channelName: 'private-agent.$_agentId');
                _pusher.disconnect();
              }
            }
          }
        },
      );

      await _pusher.connect();
    } catch (e) {
      debugPrint('Pusher initialization failed: $e');
    }
  }

  Future<void> _fetchInitialStatus() async {
    try {
      final status = await VninService().getVninStatus(widget.verificationId);
      if (!mounted) return;
      setState(() {
        _verificationStatus = status;
        _isLoading = false;
        _errorMessage = null;
      });

      if (status['status'] != 'pending') {
        _pollingTimer?.cancel();
        if (_agentId != null) {
          _pusher.unsubscribe(channelName: 'private-agent.$_agentId');
        }
        _pusher.disconnect();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
          _isLoading = false;
        });
      }
    }
  }

  void _handleRetry() {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _verificationStatus = null;
    });
    _initPusher();
  }

  @override
  Widget build(BuildContext context) {
    final hPad = AppDimens.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppHeaderBar(title: 'vNIN Verification Status'),
      body: Padding(
        padding: EdgeInsets.all(hPad),
        child: _errorMessage != null && _verificationStatus == null
            ? ErrorStateView(
                message: _errorMessage!,
                onRetry: _handleRetry,
              )
            : _isLoading || _verificationStatus == null
                ? const PendingStatusWidget(
                    message: 'Checking vNIN verification status...',
                  )
                : SingleChildScrollView(
                    child: VninStatusWidget(
                      responsePayload: _verificationStatus!,
                      onRetry: _handleRetry,
                    ),
                  ),
      ),
    );
  }
}
