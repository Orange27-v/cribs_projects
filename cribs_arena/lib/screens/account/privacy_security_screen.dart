import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/navigation/app_navigator.dart';
import 'package:cribs_arena/screens/account/account_verification.dart';
import 'package:cribs_arena/screens/account/change_password_screen.dart';
import 'package:cribs_arena/screens/legal/privacy_policy_screen.dart';
import 'package:cribs_arena/screens/settings/location_settings_screen.dart';
import 'package:cribs_arena/utils/snackbar_helper.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/settings_kit.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PrivacySecurityScreen extends StatefulWidget {
  const PrivacySecurityScreen({super.key});

  @override
  State<PrivacySecurityScreen> createState() => _PrivacySecurityScreenState();
}

class _PrivacySecurityScreenState extends State<PrivacySecurityScreen> {
  static const _kPrivateAccountKey = 'privacy_private_account';
  static const _kTwoFactorKey = 'privacy_two_factor';

  bool _isPrivateAccount = false;
  bool _enableTwoFactorAuth = false;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _isPrivateAccount = prefs.getBool(_kPrivateAccountKey) ?? false;
        _enableTwoFactorAuth = prefs.getBool(_kTwoFactorKey) ?? false;
      });
    } catch (_) {}
  }

  Future<void> _setPref(String key, bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(key, value);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppHeaderBar(title: 'Privacy & Security'),
          Expanded(
            child: ListView(
              padding: AppDimens.screenInsets,
              children: [
                SettingsGroup(
                  label: 'Privacy Controls',
                  children: [
                    SettingsSwitchRow(
                      icon: FeatherIcons.eyeOff,
                      title: 'Private Profile Mode',
                      description:
                          'Hide profile details until you message an agent',
                      value: _isPrivateAccount,
                      onChanged: (v) {
                        setState(() => _isPrivateAccount = v);
                        _setPref(_kPrivateAccountKey, v);
                      },
                    ),
                    SettingsRow(
                      icon: FeatherIcons.mapPin,
                      title: 'Location Permissions',
                      subtitle: 'Configure how nearby listings are found',
                      onTap: () => AppNavigator.push(
                        context,
                        const LocationSettingsScreen(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SettingsGroup(
                  label: 'Security & Verification',
                  children: [
                    SettingsSwitchRow(
                      icon: FeatherIcons.shield,
                      title: 'Two-Factor Protection',
                      description:
                          'Require confirmation on sensitive account changes',
                      accent: AppColors.success,
                      value: _enableTwoFactorAuth,
                      onChanged: (v) {
                        setState(() => _enableTwoFactorAuth = v);
                        _setPref(_kTwoFactorKey, v);
                      },
                    ),
                    SettingsRow(
                      icon: FeatherIcons.lock,
                      title: 'Change Password',
                      subtitle: 'Update your account password',
                      onTap: () => AppNavigator.push(
                        context,
                        const ChangePasswordScreen(),
                      ),
                    ),
                    SettingsRow(
                      icon: FeatherIcons.checkCircle,
                      title: 'Identity Verification',
                      subtitle: 'Manage NIN & BVN verification status',
                      onTap: () => AppNavigator.push(
                        context,
                        const AccountVerificationScreen(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SettingsGroup(
                  label: 'Your Data',
                  children: [
                    SettingsRow(
                      icon: FeatherIcons.fileText,
                      title: 'Privacy Policy',
                      onTap: () => AppNavigator.push(
                        context,
                        const PrivacyPolicyScreen(),
                      ),
                    ),
                    SettingsRow(
                      icon: FeatherIcons.download,
                      title: 'Request Account Export',
                      subtitle: 'Send a copy of your account history to email',
                      onTap: () => SnackbarHelper.showInfo(
                        context,
                        'Data export requests can be initiated via Customer Support.',
                      ),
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
