import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/provider/agent_provider.dart';
import 'package:cribs_agents/screens/account/bvn_verification_screen.dart';
import 'package:cribs_agents/screens/account/nin_verification_screen.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/settings_kit.dart';
import 'package:cribs_agents/widgets/status_badge.dart';
import 'package:cribs_agents/widgets/widgets.dart';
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
          final bool isNinVerified = agent != null && agent.isNinVerified;
          final bool isBvnVerified = agent != null && agent.isBvnVerified;
          final int completed =
              (isNinVerified ? 1 : 0) + (isBvnVerified ? 1 : 0);
          final bool allVerified = completed == 2;

          return ListView(
            padding: AppDimens.adaptiveScreenInsets(context),
            children: [
              CardContainer(
                padding: const EdgeInsets.all(16),
                borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IconTile(
                          icon: FeatherIcons.shield,
                          tone: allVerified
                              ? AppColors.success
                              : AppColors.primary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$completed of 2 checks verified',
                                style: AppTextStyles.h4.copyWith(fontSize: 15),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                allVerified
                                    ? 'Your account is cleared for wallet payouts.'
                                    : 'Complete NIN & BVN verification to unlock withdrawals.',
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusBadge(
                          text: allVerified ? 'Verified' : 'Pending',
                          color: allVerified
                              ? AppColors.success
                              : AppColors.warning,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        minHeight: 6,
                        value: completed / 2,
                        backgroundColor: AppColors.surfaceSubtle,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          allVerified ? AppColors.success : AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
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
                        : AppColors.primaryDark,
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
