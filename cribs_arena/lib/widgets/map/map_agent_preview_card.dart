import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimens.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../models/agent.dart';
import '../status_badge.dart';

/// Compact flat hairline card displayed at the bottom of the discovery map
/// when an agent marker is selected.
class MapAgentPreviewCard extends StatelessWidget {
  final Agent agent;
  final VoidCallback onClose;
  final VoidCallback onViewProfile;
  final VoidCallback? onChat;

  const MapAgentPreviewCard({
    super.key,
    required this.agent,
    required this.onClose,
    required this.onViewProfile,
    this.onChat,
  });

  @override
  Widget build(BuildContext context) {
    final photoUrl = AppFormatters.resolveStorageUrl(agent.profilePictureUrl);
    final rating = agent.averageRating ?? 0.0;
    final reviews = agent.totalReviews ?? 0;

    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      padding: const EdgeInsets.all(AppDimens.cardPadding),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
        border: Border.all(
          color: AppColors.border,
          width: AppDimens.borderWidthMedium,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.primaryLight,
                backgroundImage:
                    photoUrl.startsWith('http') ? NetworkImage(photoUrl) : null,
                child: !photoUrl.startsWith('http')
                    ? Text(
                        agent.fullName.isNotEmpty
                            ? agent.fullName[0].toUpperCase()
                            : 'A',
                        style: AppTextStyles.h3
                            .copyWith(color: AppColors.primaryDark),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            agent.fullName.isNotEmpty
                                ? agent.fullName
                                : 'Verified Agent',
                            style: AppTextStyles.h3.copyWith(fontSize: 16),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (agent.isLicensed == true) ...[
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.verified_rounded,
                            size: 16,
                            color: AppColors.primary,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        if (rating > 0) ...[
                          const Icon(Icons.star_rounded,
                              size: 14, color: AppColors.warning),
                          const SizedBox(width: 3),
                          Text(
                            '${rating.toStringAsFixed(1)} ($reviews)',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        if ((agent.area ?? '').isNotEmpty)
                          Expanded(
                            child: Text(
                              agent.area!,
                              style: AppTextStyles.bodySmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.close_rounded,
                    size: 20, color: AppColors.textMuted),
                visualDensity: VisualDensity.compact,
                tooltip: 'Dismiss',
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (agent.experienceYears != null && agent.experienceYears! > 0)
                StatusBadge(
                  text: '${agent.experienceYears} yrs exp',
                  color: AppColors.primaryDark,
                  backgroundColor: AppColors.primaryLight,
                ),
              if (agent.bookingFees != null && agent.bookingFees! > 0) ...[
                const SizedBox(width: 6),
                StatusBadge(
                  text:
                      'Fee ${AppFormatters.formatCompactNaira(agent.bookingFees!)}',
                  color: AppColors.textSecondary,
                  backgroundColor: AppColors.surfaceSubtle,
                ),
              ],
              const Spacer(),
              if (onChat != null) ...[
                OutlinedButton(
                  onPressed: onChat,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: const Text('Chat'),
                ),
                const SizedBox(width: 8),
              ],
              ElevatedButton(
                onPressed: onViewProfile,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                child: const Text('View Profile'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
