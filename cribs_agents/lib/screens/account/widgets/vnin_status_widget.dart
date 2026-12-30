import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

class VninStatusWidget extends StatelessWidget {
  final Map<String, dynamic> responsePayload;
  final VoidCallback? onRetry;

  const VninStatusWidget({
    super.key,
    required this.responsePayload,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final String status =
        responsePayload['summary']['v_nin_check']['status'] ?? 'failed';
    final String message = responsePayload['summary']['v_nin_check']
            ['message'] ??
        'vNIN verification failed.';
    IconData icon;
    Color iconColor;
    String displayStatus;
    Color statusColor;

    switch (status.toLowerCase()) {
      case 'exact_match':
        icon = FeatherIcons.checkCircle;
        iconColor = AppColors.success;
        displayStatus = 'Verified (Exact Match)';
        statusColor = AppColors.success;
        break;
      case 'partial_match':
        icon = FeatherIcons.alertTriangle;
        iconColor = AppColors.warning;
        displayStatus = 'Verified (Partial Match)';
        statusColor = AppColors.warning;
        break;
      case 'no_match':
      case 'failed':
        icon = FeatherIcons.xCircle;
        iconColor = AppColors.danger;
        displayStatus = 'Failed';
        statusColor = AppColors.danger;
        break;
      default:
        icon = FeatherIcons.info;
        iconColor = AppColors.textMuted;
        displayStatus = 'Unknown Status';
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
            'vNIN Verification Status: $displayStatus',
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
          if ((status.toLowerCase() == 'no_match' ||
                  status.toLowerCase() == 'failed') &&
              onRetry != null)
            PrimaryButton(
              text: 'Retry Verification',
              onPressed: onRetry,
            ),
        ],
      ),
    );
  }
}
