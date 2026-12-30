import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:flutter/material.dart';

class PendingStatusWidget extends StatelessWidget {
  final String message;

  const PendingStatusWidget({
    super.key,
    this.message = 'Verification in progress. Please wait...',
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CustomLoadingIndicator(
            color: AppColors.primary,
          ),
          const SizedBox(height: 20),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyLarge.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
