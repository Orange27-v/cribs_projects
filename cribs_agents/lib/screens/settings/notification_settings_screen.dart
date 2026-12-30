import 'dart:io';

import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/services/firebase_messaging_service.dart';
import 'package:cribs_agents/services/notification_settings_service.dart';
import 'package:cribs_agents/utils/snackbar_helper.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/settings_kit.dart';
import 'package:cribs_agents/widgets/state_views.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flash/flash.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  late final NotificationSettingsService _notificationService;
  bool _isLoading = true;
  Map<String, bool> _settings = {};
  String? _errorMessage;
  AuthorizationStatus? _iosAuthStatus;
  bool _requestingIOSPermission = false;

  @override
  void initState() {
    super.initState();
    _notificationService = NotificationSettingsService();
    _fetchSettings();
    _checkIOSPermissionStatus();
  }

  Future<void> _checkIOSPermissionStatus() async {
    if (kIsWeb || !Platform.isIOS) return;
    final status = await FirebaseMessagingService.getIOSAuthorizationStatus();
    if (mounted) {
      setState(() => _iosAuthStatus = status);
    }
  }

  Future<void> _enableIOSPushPermission() async {
    if (kIsWeb || !Platform.isIOS || _requestingIOSPermission) return;
    setState(() => _requestingIOSPermission = true);
    final status =
        await FirebaseMessagingService.requestIOSPushPermissionAndSync();
    if (!mounted) return;
    setState(() {
      _iosAuthStatus = status;
      _requestingIOSPermission = false;
    });
    if (status == AuthorizationStatus.denied) {
      SnackbarHelper.showError(
        context,
        'Allow Notifications in iPhone Settings > Cribs Agents to see background alerts.',
        position: FlashPosition.bottom,
      );
    } else if (status == AuthorizationStatus.authorized ||
        status == AuthorizationStatus.provisional) {
      SnackbarHelper.showSuccess(
        context,
        'iPhone push notifications enabled.',
        position: FlashPosition.bottom,
      );
    }
  }

  @override
  void dispose() {
    _notificationService.dispose();
    super.dispose();
  }

  Future<void> _fetchSettings() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await _notificationService.getNotificationSettings();
    if (!mounted) return;

    if (result.isSuccess) {
      setState(() {
        _settings = result.data!;
        _isLoading = false;
      });
    } else {
      setState(() {
        _errorMessage = result.error?.message ?? 'Failed to load settings.';
        _isLoading = false;
      });
      SnackbarHelper.showError(
        context,
        _errorMessage!,
        position: FlashPosition.bottom,
      );
    }
  }

  Future<void> _toggleSetting(String key, bool value) async {
    if (!mounted) return;
    setState(() => _settings[key] = value);

    final result =
        await _notificationService.updateNotificationSetting(key, value);
    if (!mounted) return;

    if (result.isError) {
      setState(() {
        _settings[key] = !value;
        _errorMessage = result.error?.message ?? 'Failed to update setting.';
      });
      SnackbarHelper.showError(
        context,
        _errorMessage!,
        position: FlashPosition.bottom,
      );
    } else {
      SnackbarHelper.showInfo(
        context,
        'Notification preference updated.',
        position: FlashPosition.bottom,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final showIOSBanner = !kIsWeb &&
        Platform.isIOS &&
        _iosAuthStatus != null &&
        _iosAuthStatus != AuthorizationStatus.authorized &&
        _iosAuthStatus != AuthorizationStatus.provisional;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppHeaderBar(title: 'Notification Settings'),
      body: _isLoading
          ? const LoadingIndicatorView()
          : _errorMessage != null
              ? ErrorStateView(
                  message: _errorMessage!,
                  onRetry: _fetchSettings,
                )
              : ListView(
                  padding: AppDimens.adaptiveScreenInsets(context),
                  children: [
                    if (showIOSBanner) ...[
                      SettingsGroup(
                        label: 'iPhone Push Permission',
                        children: [
                          SettingsRow(
                            icon: FeatherIcons.bellOff,
                            accent: AppColors.warning,
                            title: 'Push Alerts Off on This iPhone',
                            subtitle:
                                'Enable iOS notifications so client messages and bookings appear in background.',
                            onTap: _requestingIOSPermission
                                ? null
                                : _enableIOSPushPermission,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                    SettingsGroup(
                      label: 'Alerts & Activity',
                      children: [
                        SettingsSwitchRow(
                          icon: FeatherIcons.bell,
                          accent: AppColors.primary,
                          title: 'Push Notifications',
                          description: 'Receive general push notifications.',
                          value: _settings['push_notifications_enabled'] ?? false,
                          onChanged: (val) =>
                              _toggleSetting('push_notifications_enabled', val),
                        ),
                        SettingsSwitchRow(
                          icon: FeatherIcons.messageCircle,
                          accent: const Color(0xFF0EA5E9),
                          title: 'New Messages',
                          description:
                              'Get notified when clients send chat messages.',
                          value: _settings['new_messages_enabled'] ?? false,
                          onChanged: (val) =>
                              _toggleSetting('new_messages_enabled', val),
                        ),
                        SettingsSwitchRow(
                          icon: FeatherIcons.home,
                          accent: AppColors.warning,
                          title: 'Listing & Lead Activity',
                          description:
                              'Alerts for saves, inquiries, and inspections.',
                          value: _settings['new_listings_enabled'] ?? false,
                          onChanged: (val) =>
                              _toggleSetting('new_listings_enabled', val),
                        ),
                        SettingsSwitchRow(
                          icon: FeatherIcons.trendingUp,
                          accent: AppColors.success,
                          title: 'Price & Offer Updates',
                          description:
                              'Updates on listing pricing and offers.',
                          value: _settings['price_changes_enabled'] ?? false,
                          onChanged: (val) =>
                              _toggleSetting('price_changes_enabled', val),
                        ),
                        SettingsSwitchRow(
                          icon: FeatherIcons.info,
                          accent: AppColors.textSecondary,
                          title: 'App Updates & News',
                          description:
                              'Important product announcements and releases.',
                          value: _settings['app_updates_enabled'] ?? false,
                          onChanged: (val) =>
                              _toggleSetting('app_updates_enabled', val),
                        ),
                      ],
                    ),
                  ],
                ),
    );
  }
}
