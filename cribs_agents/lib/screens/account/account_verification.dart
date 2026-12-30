import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/provider/agent_provider.dart';
import 'package:cribs_agents/screens/account/bvn_verification_screen.dart';
import 'package:cribs_agents/screens/account/nin_verification_screen.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/settings_kit.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AccountVerificationScreen extends StatelessWidget {
  const AccountVerificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppHeaderBar(title: 'Verification'),
      body: Consumer<AgentProvider>(
        builder: (context, agentProvider, _) {
          final agent = agentProvider.agent;
          final isNinVerified = agent != null && agent.isNinVerified;
          final isBvnVerified = agent != null && agent.isBvnVerified;

          return ListView(
            padding: AppDimens.adaptiveScreenInsets(context),
            children: [
              SettingsGroup(
                label: 'Identity Checks',
                children: [
                  SettingsRow(
                    icon: FeatherIcons.shield,
                    accent: isNinVerified ? AppColors.success : AppColors.primary,
                    title: 'NIN Verification',
                    subtitle: isNinVerified
                        ? 'Your National Identification Number is verified'
                        : 'Verify using your 11-digit NIN',
                    value: isNinVerified ? 'Verified' : 'Required',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const NinVerificationScreen(),
                      ),
                    ),
                  ),
                  SettingsRow(
                    icon: FeatherIcons.creditCard,
                    accent: isBvnVerified
                        ? AppColors.success
                        : const Color(0xFF6366F1),
                    title: 'BVN Verification',
                    subtitle: isBvnVerified
                        ? 'Your Bank Verification Number is verified'
                        : 'Verify using your 11-digit BVN',
                    value: isBvnVerified ? 'Verified' : 'Required',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const BvnVerificationScreen(),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
