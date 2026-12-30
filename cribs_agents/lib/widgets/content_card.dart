import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_dimens.dart';
import '../core/constants/app_text_styles.dart';
import 'status_badge.dart';

/// Modular flat card with hairline border, optional section header, badge counter,
/// and trailing "See all" action.
class ContentCard extends StatelessWidget {
  final String? title;
  final int? badgeCount;
  final List<Widget>? headerActions;
  final VoidCallback? onViewAll;
  final String viewAllLabel;
  final Widget child;
  final bool expandChild;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? headerPadding;
  final Color? backgroundColor;

  const ContentCard({
    super.key,
    this.title,
    this.badgeCount,
    this.headerActions,
    this.onViewAll,
    this.viewAllLabel = 'See all',
    required this.child,
    this.expandChild = false,
    this.padding = const EdgeInsets.all(AppDimens.cardPadding),
    this.headerPadding,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimens.radius),
        border: Border.all(
          color: AppColors.border,
          width: AppDimens.borderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null) ...[
            Padding(
              padding: headerPadding ?? EdgeInsets.zero,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            title!,
                            style: AppTextStyles.h3,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (badgeCount != null && badgeCount! > 0) ...[
                          const SizedBox(width: 8),
                          StatusBadge(
                            text: '$badgeCount',
                            color: AppColors.textInverse,
                            backgroundColor: AppColors.primary,
                          ),
                        ],
                      ],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (headerActions != null) ...headerActions!,
                      if (onViewAll != null)
                        InkWell(
                          onTap: onViewAll,
                          borderRadius:
                              BorderRadius.circular(AppDimens.radiusSmall),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 4,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  viewAllLabel,
                                  style: AppTextStyles.caption.copyWith(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                const Icon(
                                  FeatherIcons.chevronRight,
                                  size: 15,
                                  color: AppColors.primary,
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            const Divider(height: 0.5, thickness: 0.5, color: AppColors.border),
            if (headerPadding == null) const SizedBox(height: 12),
          ],
          if (expandChild) Expanded(child: child) else child,
        ],
      ),
    );
  }
}

/// Compact uppercase section header.
class SectionLabel extends StatelessWidget {
  final String text;
  final VoidCallback? onAction;
  final String actionLabel;

  const SectionLabel({
    super.key,
    required this.text,
    this.onAction,
    this.actionLabel = 'See all',
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          text.toUpperCase(),
          style: AppTextStyles.caption.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
            letterSpacing: 0.7,
          ),
        ),
        if (onAction != null)
          InkWell(
            onTap: onAction,
            borderRadius: BorderRadius.circular(AppDimens.radiusSmall),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actionLabel,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    FeatherIcons.chevronRight,
                    size: 15,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
