import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/content_card.dart';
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
    final horizontalPad = AppDimens.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppHeaderBar(title: 'Privacy & Security'),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPad,
          vertical: 16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'PRIVACY',
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: 0.7,
              ),
            ),
            const SizedBox(height: 10),
            _buildSettingTile(
              title: 'Private Account',
              subtitle: 'Make your account private',
              trailing: Switch(
                value: _isPrivateAccount,
                onChanged: (value) {
                  setState(() => _isPrivateAccount = value);
                },
                activeThumbColor: AppColors.primary,
              ),
            ),
            const SizedBox(height: 10),
            _buildSettingTile(
              title: 'Location Services',
              subtitle: 'Allow app to access your location',
              trailing: Switch(
                value: _enableLocationServices,
                onChanged: (value) {
                  setState(() => _enableLocationServices = value);
                },
                activeThumbColor: AppColors.primary,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'SECURITY',
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: 0.7,
              ),
            ),
            const SizedBox(height: 10),
            _buildSettingTile(
              title: 'Two-Factor Authentication',
              subtitle: 'Add an extra layer of security',
              trailing: Switch(
                value: _enableTwoFactorAuth,
                onChanged: (value) {
                  setState(() => _enableTwoFactorAuth = value);
                },
                activeThumbColor: AppColors.primary,
              ),
            ),
            const SizedBox(height: 10),
            _buildSettingTile(
              title: 'Manage Devices',
              subtitle: "See where you're logged in",
              onTap: () => debugPrint('Manage Devices tapped'),
            ),
            const SizedBox(height: 10),
            _buildSettingTile(
              title: 'Download Your Data',
              subtitle: 'Get a copy of your account data',
              onTap: () => debugPrint('Download Your Data tapped'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingTile({
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: ContentCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.h4.copyWith(fontSize: 15),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 3),
                    Text(subtitle, style: AppTextStyles.bodySmall),
                  ],
                ],
              ),
            ),
            if (trailing != null) trailing,
            if (onTap != null && trailing == null)
              const Icon(
                FeatherIcons.chevronRight,
                size: 18,
                color: AppColors.textMuted,
              ),
          ],
        ),
      ),
    );
  }
}
