import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/screens/account/widgets/verification_form_card.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

class NinStatusWidget extends StatelessWidget {
  final Map<String, dynamic> responsePayload;
  final VoidCallback? onRetry;

  const NinStatusWidget({
    super.key,
    required this.responsePayload,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final String status =
        responsePayload['status']?.toString().toLowerCase() ?? 'failed';
    final String message = responsePayload['message']?.toString() ??
        'NIN verification status unknown.';

    final (IconData icon, Color color, String badge) = switch (status) {
      'verified' => (FeatherIcons.checkCircle, AppColors.success, 'Verified'),
      'failed' => (FeatherIcons.xCircle, AppColors.danger, 'Failed'),
      'pending' => (FeatherIcons.clock, AppColors.warning, 'Pending'),
      _ => (FeatherIcons.info, AppColors.textMuted, 'Unknown'),
    };

    return VerificationResultCard(
      icon: icon,
      statusColor: color,
      badgeText: badge,
      title: 'NIN Verification',
      message: message,
      showRetry: status == 'failed',
      showDone: status == 'verified',
      onRetry: onRetry,
    );
  }
}
