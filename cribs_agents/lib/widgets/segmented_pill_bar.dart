import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_dimens.dart';
import '../core/constants/app_text_styles.dart';

/// Descriptor for a single segment inside [SegmentedPillBar].
class SegmentTabItem {
  final String label;
  final IconData? icon;
  final int badgeCount;

  const SegmentTabItem({
    required this.label,
    this.icon,
    this.badgeCount = 0,
  });
}

/// Unified flat segmented pill switcher used across Dashboard/Map, Leads,
/// Properties, Schedule, and Wallet filters.
class SegmentedPillBar extends StatelessWidget {
  final List<SegmentTabItem> items;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final EdgeInsetsGeometry padding;

  const SegmentedPillBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onChanged,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: AppColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(AppDimens.radius),
          border: Border.all(
            color: AppColors.border,
            width: AppDimens.borderWidth,
          ),
        ),
        child: Row(
          children: List.generate(items.length, (index) {
            final item = items[index];
            final selected = index == selectedIndex;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(left: index == 0 ? 0 : 4),
                child: Material(
                  color: selected ? AppColors.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppDimens.radius - 2),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppDimens.radius - 2),
                    onTap: () => onChanged(index),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        vertical: 9,
                        horizontal: items.length > 3 ? 4 : 8,
                      ),
                      decoration: selected
                          ? BoxDecoration(
                              borderRadius:
                                  BorderRadius.circular(AppDimens.radius - 2),
                              border: Border.all(
                                color: AppColors.border,
                                width: AppDimens.borderWidth,
                              ),
                            )
                          : null,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (item.icon != null) ...[
                            Icon(
                              item.icon,
                              size: 16,
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                            ),
                            const SizedBox(width: 6),
                          ],
                          Flexible(
                            child: Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.button.copyWith(
                                fontSize: items.length > 3 ? 12 : 13,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ),
                          if (item.badgeCount > 0) ...[
                            const SizedBox(width: 5),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5.5,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.textMuted,
                                borderRadius:
                                    BorderRadius.circular(AppDimens.radiusPill),
                              ),
                              child: Text(
                                item.badgeCount > 99
                                    ? '99+'
                                    : '${item.badgeCount}',
                                style: const TextStyle(
                                  color: AppColors.textInverse,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
