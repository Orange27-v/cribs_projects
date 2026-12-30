import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/core/utils/formatters.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

import '../../../constants.dart';
import '../../../models/agent.dart';

/// Soft-cyan Cribs Arena-styled card for compact agent/client directory grids.
class AgentCard extends StatelessWidget {
  static const String _placeholderAsset = 'assets/images/default_profile.jpg';

  final Agent agent;
  final VoidCallback? onChatPressed;
  final VoidCallback? onTap;
  final String subtitle;
  final bool isOnline;
  final Color? backgroundColor;

  const AgentCard({
    super.key,
    required this.agent,
    this.onChatPressed,
    this.onTap,
    this.subtitle = 'Licensed Agent',
    this.isOnline = true,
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

  Widget _buildAvatar() {
    final resolved = AppFormatters.resolveStorageUrl(agent.imageUrl);
    final isNetwork = resolved.startsWith('http://') ||
        resolved.startsWith('https://');
    final isDefault =
        agent.imageUrl.trim().isEmpty || agent.imageUrl.contains('default_profile');

    final Widget imageWidget;
    if (isNetwork && !isDefault) {
      imageWidget = Image.network(
        resolved,
        width: 56,
        height: 56,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Image.asset(
          _placeholderAsset,
          width: 56,
          height: 56,
          fit: BoxFit.cover,
        ),
      );
    } else if (agent.imageUrl.startsWith('assets/') && !isDefault) {
      imageWidget = Image.asset(
        agent.imageUrl,
        width: 56,
        height: 56,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Image.asset(
          _placeholderAsset,
          width: 56,
          height: 56,
          fit: BoxFit.cover,
        ),
      );
    } else {
      imageWidget = Image.asset(
        _placeholderAsset,
        width: 56,
        height: 56,
        fit: BoxFit.cover,
      );
    }

    return Stack(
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
          child: imageWidget,
        ),
        Positioned(
          bottom: 1,
          right: 1,
          child: Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: isOnline ? AppColors.success : AppColors.textMuted,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.surface, width: 2),
            ),
          ),
        ),
      ],
    );
  }

  void _defaultAction(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Chat with ${agent.name}'),
        duration: kDuration2s,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cardBg = backgroundColor ?? AppColors.clientCardTint;
    final primaryAction = onChatPressed ?? () => _defaultAction(context);

    return SizedBox(
      width: AppDimens.carouselItemWidth(
        context,
        fraction: 0.48,
        minWidth: 160,
        maxWidth: 200,
      ),
      child: Material(
        color: cardBg,
        borderRadius: BorderRadius.circular(AppDimens.radius),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDimens.radius),
          onTap: onTap ?? primaryAction,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppDimens.radius),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.16),
                width: AppDimens.borderWidth,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildAvatar(),
                const SizedBox(height: 8),
                Text(
                  agent.name.isNotEmpty ? agent.name : 'Verified Agent',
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
                  subtitle,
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
                    _buildReviewStars(agent.reviews),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        '${agent.reviews} reviews',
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
                InkWell(
                  borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                  onTap: primaryAction,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppDimens.radiusPill),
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
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
