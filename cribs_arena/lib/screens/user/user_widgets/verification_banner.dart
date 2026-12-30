import 'dart:async';

import 'package:cribs_arena/provider/user_provider.dart';
import 'package:cribs_arena/screens/account/bvn_verification_screen.dart';
import 'package:cribs_arena/screens/account/nin_screens/nin_verification_details_screen.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:marquee/marquee.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimens.dart';
import '../../../core/constants/app_text_styles.dart';

/// Continuously scrolling verification ticker shown at the top of HomeScreen.
class VerificationBanner extends StatefulWidget {
  const VerificationBanner({super.key});

  @override
  State<VerificationBanner> createState() => _VerificationBannerState();
}

class _VerificationBannerState extends State<VerificationBanner> {
  bool _isDismissed = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _dismissBanner() {
    setState(() => _isDismissed = true);
    _timer?.cancel();
    _timer = Timer(const Duration(minutes: 5), () {
      if (mounted) setState(() => _isDismissed = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isDismissed) return const SizedBox.shrink();

    final user = context.watch<UserProvider>().user;
    final bool isNinVerified = (user?['nin_verification'] ?? 0) == 1;
    final bool isBvnVerified = (user?['bvn_verification'] ?? 0) == 1;

    if (isNinVerified && isBvnVerified) {
      return const SizedBox.shrink();
    }

    final String message = !isNinVerified && !isBvnVerified
        ? 'Verify your NIN and BVN to unlock all features and gain trust from agents'
        : !isNinVerified
            ? 'Verify your NIN to unlock full access and gain trust from agents'
            : 'Great! Your NIN is verified. Complete BVN verification to finish your profile';

    return Container(
      margin: EdgeInsets.fromLTRB(
        AppDimens.horizontalPadding(context),
        6,
        AppDimens.horizontalPadding(context),
        4,
      ),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(AppDimens.radiusSmall + 2),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.25),
          width: AppDimens.borderWidth,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimens.radiusSmall + 2),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => !isNinVerified
                  ? const NinVerificationDetailsScreen()
                  : const BvnVerificationScreen(),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            children: [
              const Icon(
                FeatherIcons.shield,
                size: 15,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 20,
                  child: Marquee(
                    text: message,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w600,
                      fontSize: 11.5,
                    ),
                    scrollAxis: Axis.horizontal,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    blankSpace: 48.0,
                    velocity: 32.0,
                    pauseAfterRound: const Duration(seconds: 2),
                    startPadding: 8.0,
                    accelerationDuration: const Duration(milliseconds: 800),
                    accelerationCurve: Curves.linear,
                    decelerationDuration: const Duration(milliseconds: 400),
                    decelerationCurve: Curves.easeOut,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: _dismissBanner,
                borderRadius: BorderRadius.circular(12),
                child: const Padding(
                  padding: EdgeInsets.all(2),
                  child: Icon(
                    FeatherIcons.x,
                    size: 14,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
