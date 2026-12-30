import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/core/navigation/app_navigator.dart';
import 'package:cribs_arena/provider/user_provider.dart';
import 'package:cribs_arena/screens/account/address_verification_screen.dart';
import 'package:cribs_arena/screens/account/bvn_verification_screen.dart';
import 'package:cribs_arena/screens/account/face_verification_screen.dart';
import 'package:cribs_arena/screens/account/nin_screens/nin_verification_details_screen.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/content_card.dart';
import 'package:cribs_arena/widgets/settings_kit.dart';
import 'package:cribs_arena/widgets/status_badge.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AccountVerificationScreen extends StatelessWidget {
  const AccountVerificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>().user;
    final isNinVerified = user != null && user['nin_verification'] == 1;
    final isBvnVerified = user != null && user['bvn_verification'] == 1;
    final completedCount = (isNinVerified ? 1 : 0) + (isBvnVerified ? 1 : 0);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppHeaderBar(title: 'Identity Verification'),
          Expanded(
            child: ListView(
              padding: AppDimens.screenInsets,
              children: [
                ContentCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          IconTile(
                            icon: completedCount == 2
                                ? FeatherIcons.checkCircle
                                : FeatherIcons.shield,
                            tone: completedCount == 2
                                ? AppColors.success
                                : AppColors.primary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  completedCount == 2
                                      ? 'Identity Fully Verified'
                                      : 'Complete Your Verification',
                                  style:
                                      AppTextStyles.h3.copyWith(fontSize: 16),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$completedCount of 2 primary checks completed',
                                  style: AppTextStyles.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          StatusBadge(
                            text: '$completedCount/2',
                            color: completedCount == 2
                                ? AppColors.success
                                : AppColors.primary,
                            backgroundColor: completedCount == 2
                                ? AppColors.successLight
                                : AppColors.primaryLight,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: completedCount / 2,
                          minHeight: 6,
                          backgroundColor: AppColors.surfaceSubtle,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            completedCount == 2
                                ? AppColors.success
                                : AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Verified members unlock instant agent chats, faster inspection bookings, and trusted profile badges.',
                        style: AppTextStyles.bodySmall.copyWith(height: 1.45),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SettingsGroup(
                  label: 'Primary Identity Checks',
                  children: [
                    SettingsRow(
                      icon: FeatherIcons.shield,
                      title: 'NIN Verification',
                      subtitle: isNinVerified
                          ? 'National Identity Number verified'
                          : 'Verify directly with your 11-digit NIN',
                      accent:
                          isNinVerified ? AppColors.success : AppColors.primary,
                      trailing: StatusBadge(
                        text: isNinVerified ? 'Verified' : 'Verify',
                        color: isNinVerified
                            ? AppColors.success
                            : AppColors.primary,
                        backgroundColor: isNinVerified
                            ? AppColors.successLight
                            : AppColors.primaryLight,
                      ),
                      onTap: () => AppNavigator.push(
                        context,
                        const NinVerificationDetailsScreen(),
                      ),
                    ),
                    SettingsRow(
                      icon: FeatherIcons.creditCard,
                      title: 'BVN Verification',
                      subtitle: isBvnVerified
                          ? 'Bank Verification Number verified'
                          : 'Verify using your 11-digit BVN',
                      accent:
                          isBvnVerified ? AppColors.success : AppColors.primary,
                      trailing: StatusBadge(
                        text: isBvnVerified ? 'Verified' : 'Verify',
                        color: isBvnVerified
                            ? AppColors.success
                            : AppColors.primary,
                        backgroundColor: isBvnVerified
                            ? AppColors.successLight
                            : AppColors.primaryLight,
                      ),
                      onTap: () => AppNavigator.push(
                        context,
                        const BvnVerificationScreen(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SettingsGroup(
                  label: 'Additional Trust Checks',
                  children: [
                    SettingsRow(
                      icon: FeatherIcons.mapPin,
                      title: 'Address Verification',
                      subtitle: 'Upload a recent utility bill',
                      onTap: () => AppNavigator.push(
                        context,
                        const AddressVerificationScreen(),
                      ),
                    ),
                    SettingsRow(
                      icon: FeatherIcons.camera,
                      title: 'Face Liveness Check',
                      subtitle: 'Quick guided facial confirmation',
                      onTap: () => AppNavigator.push(
                        context,
                        const FaceVerificationScreen(),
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
