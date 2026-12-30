import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/screens/account/nin_screens/nin_verification_details_screen.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/settings_kit.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

class NinVerificationScreen extends StatelessWidget {
  const NinVerificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppHeaderBar(title: 'NIN Verification'),
      body: ListView(
        padding: AppDimens.adaptiveScreenInsets(context),
        children: [
          Text(
            'Verify your identity using your 11-digit National Identification Number.',
            style: AppTextStyles.bodyMedium,
          ),
          const SizedBox(height: 16),
          SettingsGroup(
            children: [
              SettingsRow(
                icon: FeatherIcons.checkCircle,
                accent: AppColors.primary,
                title: 'Standard NIN Verification',
                subtitle: 'Match your name and NIN with NIMC records',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const NinVerificationDetailsScreen(),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
