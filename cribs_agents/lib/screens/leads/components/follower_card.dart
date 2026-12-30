import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/models/follower.dart';
import 'package:cribs_agents/widgets/app_network_image.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;

/// Compact 2-column grid card for users following an agent.
class FollowerCard extends StatelessWidget {
  final Follower follower;
  final VoidCallback? onChatPressed;

  const FollowerCard({
    super.key,
    required this.follower,
    this.onChatPressed,
  });

  @override
  Widget build(BuildContext context) {
    final user = follower.user;
    final parsedDate = follower.createdAt != null
        ? DateTime.tryParse(follower.createdAt!)
        : null;
    final followedDate = parsedDate != null ? timeago.format(parsedDate) : '';

    return CardContainer(
      padding: const EdgeInsets.all(10),
      borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.25),
                  width: 1.5,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: AppNetworkImage.avatar(
                imagePath: user?.profilePictureUrl,
                width: 42,
                height: 42,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            user?.fullName ?? 'Unknown User',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTextStyles.h4.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 5),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 3,
              ),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(AppDimens.radiusPill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    FeatherIcons.bookmark,
                    size: 10.5,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      'Saved You',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 10,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (followedDate.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              followedDate,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTextStyles.caption.copyWith(fontSize: 10),
            ),
          ],
          const SizedBox(height: 10),
          InkWell(
            onTap: onChatPressed,
            borderRadius: BorderRadius.circular(AppDimens.radiusPill),
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.22),
                  width: AppDimens.borderWidth,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    FeatherIcons.messageCircle,
                    size: 13.5,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      'Chat',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.button.copyWith(
                        fontSize: 12.5,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
