import 'dart:io';

import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/services/firebase_messaging_service.dart';
import 'package:cribs_arena/services/notification_settings_service.dart';
import 'package:cribs_arena/utils/snackbar_helper.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/settings_kit.dart';
import 'package:cribs_arena/widgets/state_views.dart';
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
        'Allow Notifications in iPhone Settings > Cribs Arena to see background alerts.',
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
      return;
    }

    if (key == 'push_notifications_enabled' &&
        value &&
        !kIsWeb &&
        Platform.isIOS) {
      await _enableIOSPushPermission();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppHeaderBar(title: 'Notification Settings'),
          Expanded(
            child: _isLoading
                ? const LoadingIndicatorView(message: 'Loading preferences...')
                : _errorMessage != null && _settings.isEmpty
                    ? ErrorStateView(
                        message: _errorMessage!,
                        onRetry: _fetchSettings,
                      )
                    : ListView(
                        padding: AppDimens.screenInsets,
                        children: [
                          if (!kIsWeb &&
                              Platform.isIOS &&
                              (_settings['push_notifications_enabled'] ??
                                  false) &&
                              _iosAuthStatus != null &&
                              _iosAuthStatus !=
                                  AuthorizationStatus.authorized &&
                              _iosAuthStatus !=
                                  AuthorizationStatus.provisional) ...[
                            Container(
                              margin: const EdgeInsets.only(bottom: 16),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius:
                                    BorderRadius.circular(AppDimens.radius),
                                border: Border.all(
                                  color:
                                      AppColors.primary.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    FeatherIcons.bell,
                                    size: 18,
                                    color: AppColors.primaryDark,
                                  ),
                                  const SizedBox(width: 12),
                                  const Expanded(
                                    child: Text(
                                      'Allow iPhone alerts to receive background & lock-screen notifications.',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  TextButton(
                                    onPressed: _requestingIOSPermission
                                        ? null
                                        : _enableIOSPushPermission,
                                    child: Text(
                                      _requestingIOSPermission
                                          ? 'Enabling...'
                                          : 'Enable',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          SettingsGroup(
                            label: 'Messages & General',
                            children: [
                              SettingsSwitchRow(
                                icon: FeatherIcons.bell,
                                title: 'Push Notifications',
                                description:
                                    'Receive general push alerts on this device',
                                value:
                                    _settings['push_notifications_enabled'] ??
                                        false,
                                onChanged: (v) => _toggleSetting(
                                    'push_notifications_enabled', v),
                              ),
                              SettingsSwitchRow(
                                icon: FeatherIcons.messageCircle,
                                title: 'New Messages',
                                description:
                                    'Alerts when an agent replies in chat',
                                value:
                                    _settings['new_messages_enabled'] ?? false,
                                onChanged: (v) =>
                                    _toggleSetting('new_messages_enabled', v),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          SettingsGroup(
                            label: 'Listings & Updates',
                            children: [
                              SettingsSwitchRow(
                                icon: FeatherIcons.home,
                                title: 'New Listings',
                                description:
                                    'Properties matching your discovery area',
                                value:
                                    _settings['new_listings_enabled'] ?? false,
                                onChanged: (v) =>
                                    _toggleSetting('new_listings_enabled', v),
                              ),
                              SettingsSwitchRow(
                                icon: FeatherIcons.trendingDown,
                                title: 'Price Changes',
                                description:
                                    'Price updates on bookmarked properties',
                                value:
                                    _settings['price_changes_enabled'] ?? false,
                                onChanged: (v) =>
                                    _toggleSetting('price_changes_enabled', v),
                              ),
                              SettingsSwitchRow(
                                icon: FeatherIcons.info,
                                title: 'App Updates & Announcements',
                                description:
                                    'Important feature releases and safety notices',
                                value:
                                    _settings['app_updates_enabled'] ?? false,
                                onChanged: (v) =>
                                    _toggleSetting('app_updates_enabled', v),
                              ),
                            ],
                          ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}
