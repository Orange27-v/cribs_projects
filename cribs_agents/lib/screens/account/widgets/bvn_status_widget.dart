import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

class BvnStatusWidget extends StatelessWidget {
  final Map<String, dynamic> responsePayload;
  final VoidCallback? onRetry;

  const BvnStatusWidget({
    super.key,
    required this.responsePayload,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    // Handle the actual backend response structure
    final String status = responsePayload['status'] ?? 'failed';
    final String message =
        responsePayload['message'] ?? 'BVN verification status unknown.';

    IconData icon;
    Color iconColor;
    String displayStatus;
    Color statusColor;

    switch (status.toLowerCase()) {
      case 'verified':
        icon = FeatherIcons.checkCircle;
        iconColor = AppColors.success;
        displayStatus = 'Verified';
        statusColor = AppColors.success;
        break;
      case 'failed':
        icon = FeatherIcons.xCircle;
        iconColor = AppColors.danger;
        displayStatus = 'Failed';
        statusColor = AppColors.danger;
        break;
      case 'pending':
        icon = FeatherIcons.clock;
        iconColor = AppColors.warning;
        displayStatus = 'Pending';
        statusColor = AppColors.warning;
        break;
      default:
        icon = FeatherIcons.info;
        iconColor = AppColors.textMuted;
        displayStatus = 'Unknown';
        statusColor = AppColors.textMuted;
        break;
    }

    return CardContainer(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 68, color: iconColor),
          const SizedBox(height: 20),
          Text(
            'BVN Verification Status: $displayStatus',
            textAlign: TextAlign.center,
            style: AppTextStyles.h4.copyWith(
              fontSize: 16,
              color: statusColor,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium,
          ),
          const SizedBox(height: 24),
          if (status.toLowerCase() == 'failed' && onRetry != null)
            PrimaryButton(
              text: 'Retry Verification',
              onPressed: onRetry,
            ),
          if (status.toLowerCase() == 'verified')
            PrimaryButton(
              text: 'Done',
              onPressed: () => Navigator.of(context).pop(),
            ),
        ],
      ),
    );
  }
}
