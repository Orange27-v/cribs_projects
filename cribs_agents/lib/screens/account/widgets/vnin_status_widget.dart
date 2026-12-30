import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/screens/account/widgets/verification_form_card.dart';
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
    final vninCheck = responsePayload['summary']?['v_nin_check'];
    final String status =
        (vninCheck is Map ? vninCheck['status']?.toString() : null)
                ?.toLowerCase() ??
            responsePayload['status']?.toString().toLowerCase() ??
            'failed';
    final String message =
        (vninCheck is Map ? vninCheck['message']?.toString() : null) ??
            responsePayload['message']?.toString() ??
            'vNIN verification failed.';

    final (IconData icon, Color color, String badge) = switch (status) {
      'exact_match' || 'verified' => (
          FeatherIcons.checkCircle,
          AppColors.success,
          'Verified',
        ),
      'partial_match' => (
          FeatherIcons.alertTriangle,
          AppColors.warning,
          'Partial Match',
        ),
      'no_match' || 'failed' => (
          FeatherIcons.xCircle,
          AppColors.danger,
          'Failed',
        ),
      _ => (FeatherIcons.info, AppColors.textMuted, 'Unknown'),
    };

    return VerificationResultCard(
      icon: icon,
      statusColor: color,
      badgeText: badge,
      title: 'vNIN Verification',
      message: message,
      showRetry: status == 'no_match' || status == 'failed',
      showDone: status == 'exact_match' || status == 'verified',
      onRetry: onRetry,
    );
  }
}
