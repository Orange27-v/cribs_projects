import 'dart:async';
import 'dart:convert';
import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:cribs_agents/services/nin_service.dart';
import 'package:cribs_agents/screens/account/widgets/pending_status_widget.dart';
import 'package:cribs_agents/screens/account/widgets/nin_status_widget.dart';
import 'package:cribs_agents/utils/snackbar_helper.dart';
import 'package:cribs_agents/utils/error_handler.dart';
import 'package:flash/flash.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:cribs_agents/provider/agent_provider.dart';
import 'package:cribs_agents/services/auth_service.dart';
import 'package:pusher_channels_flutter/pusher_channels_flutter.dart';
import 'package:http/http.dart' as http;

class NinStatusScreen extends StatefulWidget {
  final String verificationId;

  const NinStatusScreen({super.key, required this.verificationId});

  @override
  State<NinStatusScreen> createState() => _NinStatusScreenState();
}

class _NinStatusScreenState extends State<NinStatusScreen> {
  Map<String, dynamic>? _verificationStatus;
  bool _isLoading = true;
  String? _errorMessage;
  final PusherChannelsFlutter _pusher = PusherChannelsFlutter.getInstance();
  int? _agentId; // To store the current agent's ID
  Timer? _pollingTimer; // Timer for polling status updates
  int _pollAttempts = 0;
  static const int _maxPollAttempts = 20;
  final AuthService _authService = AuthService();

  @override
  void initState() {
    super.initState();
    _initPusher(); // Initialize Pusher for real-time updates
  }

  @override
  void dispose() {
    _pollingTimer?.cancel(); // Cancel polling timer
    if (_agentId != null) {
      _pusher.unsubscribe(channelName: 'private-agent.$_agentId');
    }
    _pusher.disconnect();
    super.dispose();
  }

  Future<void> _refreshUserProfile() async {
    try {
      await Provider.of<AgentProvider>(context, listen: false).refreshProfile();
    } catch (e) {
      // Silently fail - not critical
    }
  }

  Future<void> _initPusher() async {
    final agentProvider = Provider.of<AgentProvider>(context, listen: false);
    _agentId = agentProvider.agent?.id;

    if (_agentId == null) {
      if (mounted) {
        SnackbarHelper.showError(
            context, 'Agent not logged in. Cannot listen for updates.',
            position: FlashPosition.bottom);
        setState(() {
          _isLoading = false;
          _errorMessage = 'Agent not logged in.';
        });
      }
      return;
    }

    // Start with initial fetch
    await _fetchInitialStatus();

    // Start polling for status updates (every 3 seconds)
    _startPolling();

    // Optional: Still try to connect Pusher for real-time updates
    _initPusherConnection();
  }

  void _startPolling() {
    _pollAttempts = 0;
    _pollingTimer?.cancel();
    // Poll every 3 seconds while status is pending (up to 60s before manual retry).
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
                'Verification is taking longer than expected. Tap Try Again to check status.';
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
            } else {
              throw Exception("Failed to authorize: ${response.statusCode}");
            }
          },
          onConnectionStateChange: (currentState, previousState) {
            // Connection state changed
          },
          onError: (message, code, e) {
            // Pusher error - continue with polling
          });

      await _pusher.subscribe(
          channelName: 'private-agent.$_agentId',
          onEvent: (event) {
            if (event.eventName == 'verification.updated') {
              if (event.data != null) {
                dynamic decodedData;
                if (event.data is String) {
                  decodedData = jsonDecode(event.data);
                } else {
                  decodedData = event.data;
                }

                final verification = decodedData['verification'];
                if (verification != null &&
                    verification['verification_id'] == widget.verificationId) {
                  if (mounted) {
                    setState(() {
                      _verificationStatus = verification;
                      _isLoading = false;
                      _errorMessage = null;
                    });

                    // Stop polling since we got real-time update
                    _pollingTimer?.cancel();

                    if (verification['status'] != 'pending') {
                      _pusher.unsubscribe(
                          channelName: 'private-agent.$_agentId');
                      _pusher.disconnect();

                      if (verification['status'] == 'verified') {
                        _refreshUserProfile();
                      }
                    }
                    SnackbarHelper.showSuccess(context,
                        'Verification status updated to: ${verification['status']}',
                        position: FlashPosition.bottom);
                  }
                }
              }
            }
          });

      await _pusher.connect();
    } catch (e) {
      // Continue with polling even if Pusher fails
    }
  }

  Future<void> _fetchInitialStatus() async {
    try {
      final ninService = NinService(); // Renamed from _ninService
      final status = await ninService.getNinStatus(widget.verificationId);
      if (mounted) {
        setState(() {
          _verificationStatus = status;
          _isLoading = false;
          _errorMessage = null;
        });

        if (status['status'] != 'pending') {
          // Stop polling if we have a final status
          _pollingTimer?.cancel();

          if (_agentId != null) {
            _pusher.unsubscribe(channelName: 'private-agent.$_agentId');
          }
          _pusher.disconnect();

          if (status['status'] == 'verified') {
            _refreshUserProfile();
          }
        }
      }
    } catch (e) {
      _pollingTimer?.cancel();
      if (mounted) {
        setState(() {
          _errorMessage = ErrorHandler.getErrorMessage(e);
          _isLoading = false;
        });
      }
    }
  }

  void _handleRetry() {
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppHeaderBar(title: 'NIN Verification'),
      body: Padding(
        padding: AppDimens.adaptiveScreenInsets(context),
        child: _isLoading
            ? const PendingStatusWidget(
                message: 'Checking NIN verification status...',
              )
            : _verificationStatus == null
                ? ErrorStateView(
                    title: 'Verification Check Paused',
                    message: _errorMessage ??
                        'Unable to retrieve NIN status right now.',
                    onRetry: () {
                      setState(() {
                        _isLoading = true;
                        _errorMessage = null;
                      });
                      _fetchInitialStatus();
                      _startPolling();
                    },
                  )
                : NinStatusWidget(
                    responsePayload: _verificationStatus!,
                    onRetry: _handleRetry,
                  ),
      ),
    );
  }
}
