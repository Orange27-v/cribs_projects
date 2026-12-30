import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/widgets/content_card.dart';
import 'package:cribs_arena/widgets/state_views.dart';
import 'package:cribs_arena/widgets/status_badge.dart';
import 'package:cribs_arena/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

class PendingStatusWidget extends StatelessWidget {
  final String message;

  const PendingStatusWidget({
    super.key,
    this.message = 'Verification in progress. Please wait...',
  });

  @override
  Widget build(BuildContext context) {
    return LoadingIndicatorView(message: message);
  }
}

/// Unified clean verification result card shared by NIN, BVN, and vNIN status screens.
class VerificationResultCard extends StatelessWidget {
  final String title;
  final String status;
  final String message;
  final VoidCallback? onRetry;

  const VerificationResultCard({
    super.key,
    required this.title,
    required this.status,
    required this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final normalized = status.toLowerCase();
    final bool isVerified =
        normalized == 'verified' || normalized == 'exact_match';
    final bool isPending =
        normalized == 'pending' || normalized == 'partial_match';
    final bool isFailed = normalized == 'failed' || normalized == 'no_match';

    final IconData icon;
    final Color color;
    final Color bg;
    final String label;

    if (isVerified) {
      icon = FeatherIcons.checkCircle;
      color = AppColors.success;
      bg = AppColors.successLight;
      label = normalized == 'exact_match' ? 'Verified (Exact)' : 'Verified';
    } else if (isPending) {
      icon = FeatherIcons.clock;
      color = AppColors.warning;
      bg = AppColors.warningLight;
      label = normalized == 'partial_match' ? 'Partial Match' : 'Pending';
    } else if (isFailed) {
      icon = FeatherIcons.alertCircle;
      color = AppColors.danger;
      bg = AppColors.dangerLight;
      label = 'Failed';
    } else {
      icon = FeatherIcons.info;
      color = AppColors.textSecondary;
      bg = AppColors.surfaceSubtle;
      label = 'Unknown';
    }

    return Center(
      child: ContentCard(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
              child: Icon(icon, size: 34, color: color),
            ),
            const SizedBox(height: 16),
            StatusBadge(text: label, color: color, backgroundColor: bg),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTextStyles.h2.copyWith(fontSize: 19),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(height: 1.5),
            ),
            const SizedBox(height: 24),
            if (isFailed && onRetry != null)
              PrimaryButton(
                text: 'Retry Verification',
                icon: const Icon(
                  FeatherIcons.refreshCw,
                  size: 16,
                  color: AppColors.textInverse,
                ),
                onPressed: onRetry,
              )
            else if (isVerified)
              PrimaryButton(
                text: 'Done',
                icon: const Icon(
                  FeatherIcons.check,
                  size: 16,
                  color: AppColors.textInverse,
                ),
                onPressed: () => Navigator.of(context).pop(),
              )
            else
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  side: const BorderSide(
                    color: AppColors.border,
                    width: AppDimens.borderWidth,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                  ),
                ),
                child: const Text('Back'),
              ),
          ],
        ),
      ),
    );
  }
}
