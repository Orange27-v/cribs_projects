import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/models/agent.dart';
import 'package:cribs_arena/screens/agents/agent_profile_bottom_sheet.dart';
import 'package:cribs_arena/widgets/app_network_image.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

/// Agent grid/carousel card retaining the signature soft-cyan tint with optional unsave action.
class AgentCard extends StatelessWidget {
  final Agent agent;
  final VoidCallback? onRemove;
  final bool showRemoveIcon;
  final Color? backgroundColor;

  const AgentCard({
    super.key,
    required this.agent,
    this.onRemove,
    this.showRemoveIcon = false,
    this.backgroundColor,
  });

  Widget _buildReviewStars(int totalReviews) {
    int starCount = 0;
    if (totalReviews > 20) starCount = 1;
    if (totalReviews >= 100) starCount = 2;
    if (totalReviews >= 200) starCount = 3;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        3,
        (index) => Icon(
          FeatherIcons.star,
          color: index < starCount ? AppColors.warning : AppColors.borderMedium,
          size: 12,
        ),
      ),
    );
  }

  void _openAgentSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AgentProfileBottomSheet(agent: agent),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fullName =
        agent.fullName.isNotEmpty ? agent.fullName : 'Verified Agent';
    final reviews = agent.totalReviews ?? 0;
    final isOnline = agent.loginStatus == 1;
    final cardBg = backgroundColor ?? AppColors.agentCardTint;

    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(AppDimens.radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimens.radius),
        onTap: () => _openAgentSheet(context),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimens.radius),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.16),
              width: AppDimens.borderWidth,
            ),
          ),
          child: Stack(
            children: [
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.surface,
                            border: Border.all(
                              color: AppColors.surface,
                              width: 1.5,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: AppNetworkImage.avatar(
                            imagePath: agent.profileImage,
                          ),
                        ),
                        Positioned(
                          bottom: 1,
                          right: 1,
                          child: Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: isOnline
                                  ? AppColors.success
                                  : AppColors.textMuted,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.surface,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      fullName,
                      style: AppTextStyles.h3.copyWith(
                        fontSize: 13.5,
                        color: AppColors.primaryDark,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      agent.area?.isNotEmpty == true
                          ? agent.area!
                          : 'Licensed Agent',
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 10.5,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildReviewStars(reviews),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            '$reviews reviews',
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 10.5,
                              color: AppColors.primaryDark,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius:
                            BorderRadius.circular(AppDimens.radiusPill),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.18),
                          width: AppDimens.borderWidth,
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            FeatherIcons.messageCircle,
                            size: 13,
                            color: AppColors.primary,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Connect',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (showRemoveIcon && onRemove != null)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Tooltip(
                    message: 'Unsave agent',
                    child: Material(
                      color: AppColors.surface,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: onRemove,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.border,
                              width: AppDimens.borderWidth,
                            ),
                          ),
                          child: const Icon(
                            FeatherIcons.trash2,
                            size: 13,
                            color: AppColors.danger,
                          ),
                        ),
                      ),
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
