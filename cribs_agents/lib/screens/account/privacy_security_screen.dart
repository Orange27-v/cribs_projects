import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/utils/snackbar_helper.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/settings_kit.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

class PrivacySecurityScreen extends StatefulWidget {
  const PrivacySecurityScreen({super.key});

  @override
  State<PrivacySecurityScreen> createState() => _PrivacySecurityScreenState();
}

class _PrivacySecurityScreenState extends State<PrivacySecurityScreen> {
  bool _isPrivateAccount = false;
  bool _enableLocationServices = true;
  bool _enableTwoFactorAuth = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppHeaderBar(title: 'Privacy & Security'),
      body: ListView(
        padding: AppDimens.adaptiveScreenInsets(context),
        children: [
          SettingsGroup(
            label: 'Privacy',
            children: [
              SettingsRow(
                icon: FeatherIcons.eyeOff,
                accent: AppColors.primary,
                title: 'Private Account',
                subtitle: 'Limit profile visibility outside active leads',
                trailing: Switch.adaptive(
                  value: _isPrivateAccount,
                  activeTrackColor: AppColors.primary,
                  onChanged: (value) {
                    setState(() => _isPrivateAccount = value);
                  },
                ),
              ),
              SettingsRow(
                icon: FeatherIcons.mapPin,
                accent: AppColors.success,
                title: 'Location Services',
                subtitle: 'Allow app to match nearby clients',
                trailing: Switch.adaptive(
                  value: _enableLocationServices,
                  activeTrackColor: AppColors.primary,
                  onChanged: (value) {
                    setState(() => _enableLocationServices = value);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SettingsGroup(
            label: 'Security',
            children: [
              SettingsRow(
                icon: FeatherIcons.shield,
                accent: AppColors.primaryDark,
                title: 'Two-Factor Authentication',
                subtitle: 'Add an extra verification step on sign-in',
                trailing: Switch.adaptive(
                  value: _enableTwoFactorAuth,
                  activeTrackColor: AppColors.primary,
                  onChanged: (value) {
                    setState(() => _enableTwoFactorAuth = value);
                  },
                ),
              ),
              SettingsRow(
                icon: FeatherIcons.smartphone,
                accent: AppColors.primaryAccent,
                title: 'Manage Devices',
                subtitle: 'This device is currently signed in',
                onTap: () => SnackbarHelper.showInfo(
                  context,
                  'Only this signed-in device session is active.',
                ),
              ),
              SettingsRow(
                icon: FeatherIcons.download,
                accent: AppColors.textSecondary,
                title: 'Download Your Data',
                subtitle: 'Request a copy of your account records',
                onTap: () => SnackbarHelper.showInfo(
                  context,
                  'Data export requests can be requested via support.',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
