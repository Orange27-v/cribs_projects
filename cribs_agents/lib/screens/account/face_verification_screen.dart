import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

class FaceVerificationScreen extends StatelessWidget {
  const FaceVerificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final horizontalPad = AppDimens.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppHeaderBar(title: 'Face Verification'),
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPad, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border, width: 2.5),
              ),
              child: const CircleAvatar(
                radius: 74,
                backgroundColor: AppColors.surfaceMuted,
                backgroundImage: AssetImage('assets/images/default_profile.jpg'),
              ),
            ),
            const SizedBox(height: 28),
            Text(
              'Please position your face in the middle',
              style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            _buildVerificationStep('Smile', true),
            const SizedBox(height: 12),
            _buildVerificationStep('Blink', true),
            const SizedBox(height: 12),
            _buildVerificationStep('Turn head right', true),
            const SizedBox(height: 12),
            _buildVerificationStep('Turn head left', true),
            const Spacer(),
            PrimaryButton(
              text: 'Done',
              onPressed: () => Navigator.pop(context),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildVerificationStep(String text, bool done) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          done ? FeatherIcons.checkCircle : FeatherIcons.circle,
          color: done ? AppColors.success : AppColors.textMuted,
          size: 20,
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppDimens.radiusPill),
            border: Border.all(
              color: AppColors.border,
              width: AppDimens.borderWidth,
            ),
          ),
          child: Text(
            text,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
