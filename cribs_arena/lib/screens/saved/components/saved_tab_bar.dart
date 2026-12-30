import 'package:flutter/material.dart';

import '../../../core/constants/app_dimens.dart';
import '../../../widgets/segmented_pill_bar.dart';

/// Saved screen tab switcher delegating to unified [SegmentedPillBar].
class SavedTabBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;

  const SavedTabBar({
    super.key,
    required this.selectedIndex,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SegmentedPillBar(
      padding: const EdgeInsets.fromLTRB(
        AppDimens.screenPaddingH,
        10,
        AppDimens.screenPaddingH,
        10,
      ),
      items: const [
        SegmentTabItem(label: 'Agents', icon: Icons.people_outline_rounded),
        SegmentTabItem(label: 'Properties', icon: Icons.home_outlined),
      ],
      selectedIndex: selectedIndex,
      onChanged: onTabSelected,
    );
  }
}
