import 'package:flutter/material.dart';
import '../constants.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_text_styles.dart';

class OnboardingTitle extends StatelessWidget {
  final String title;
  final String subtitle;

  const OnboardingTitle({
    super.key,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(
        style: AppTextStyles.h1.copyWith(
          fontSize: 28,
          height: 1.05,
          letterSpacing: -0.5,
          color: AppColors.textPrimary,
        ),
        children: <TextSpan>[
          TextSpan(text: '$title\n'),
          TextSpan(
            text: subtitle,
            style: AppTextStyles.h1.copyWith(
              color: kPrimaryColor,
              fontSize: 28,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );
  }
}
