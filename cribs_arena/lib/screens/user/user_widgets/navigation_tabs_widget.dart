import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimens.dart';
import '../../../widgets/segmented_pill_bar.dart';

/// Clean segmented pill tab switcher delegating to unified [SegmentedPillBar].
class NavigationTabsWidget extends StatelessWidget {
  final int currentTabIndex;
  final GlobalKey tabBarKey;
  final double indicatorLeft;
  final double indicatorWidth;
  final ValueChanged<int> onTabChanged;

  const NavigationTabsWidget({
    super.key,
    required this.currentTabIndex,
    required this.tabBarKey,
    required this.indicatorLeft,
    required this.indicatorWidth,
    required this.onTabChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      key: tabBarKey,
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(
        AppDimens.screenPaddingH,
        8,
        AppDimens.screenPaddingH,
        10,
      ),
      child: SegmentedPillBar(
        items: const [
          SegmentTabItem(
            label: 'Explore Map',
            icon: Icons.map_outlined,
          ),
          SegmentTabItem(
            label: 'My Feed',
            icon: Icons.explore_outlined,
          ),
        ],
        selectedIndex: currentTabIndex,
        onChanged: onTabChanged,
      ),
    );
  }
}
