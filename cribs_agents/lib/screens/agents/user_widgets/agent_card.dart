import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

import '../../../constants.dart';
import '../../../models/agent.dart';

/// Flat Sendalli-styled agent summary card.
class AgentCard extends StatelessWidget {
  final Agent agent;
  final VoidCallback? onChatPressed;

  const AgentCard({
    super.key,
    required this.agent,
    this.onChatPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppDimens.carouselItemWidth(
        context,
        fraction: 0.48,
        minWidth: 160,
        maxWidth: 200,
      ),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimens.radius),
        border: Border.all(
          color: AppColors.border,
          width: AppDimens.borderWidth,
        ),
      ),
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: AppColors.surfaceMuted,
                backgroundImage: AssetImage(agent.imageUrl),
              ),
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.surface, width: 2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            agent.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.h4.copyWith(fontSize: 15),
          ),
          const SizedBox(height: 2),
          Text(
            'Licensed Agent',
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                FeatherIcons.star,
                color: AppColors.warning,
                size: 14,
              ),
              const SizedBox(width: 4),
              Text(
                agent.rating.toString(),
                style: AppTextStyles.bodySmall.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  '• ${agent.reviews} reviews',
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption,
                ),
              ),
            ],
          ),
          const Spacer(),
          InkWell(
            onTap: onChatPressed ??
                () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Chat with ${agent.name}'),
                      duration: kDuration2s,
                    ),
                  );
                },
            borderRadius: BorderRadius.circular(AppDimens.radiusPill),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.2),
                  width: AppDimens.borderWidth,
                ),
              ),
              child: const Icon(
                FeatherIcons.messageCircle,
                color: AppColors.primary,
                size: 19,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
