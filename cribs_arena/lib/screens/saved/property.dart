import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/navigation/app_navigator.dart';
import 'package:cribs_arena/models/property.dart';
import 'package:cribs_arena/screens/property/widgets/property_summary_card.dart';
import 'package:cribs_arena/screens/search/search_screen.dart';
import 'package:cribs_arena/widgets/shimmer_box.dart';
import 'package:cribs_arena/widgets/state_views.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

class PropertyTab extends StatelessWidget {
  final List<Property> properties;
  final bool isLoading;
  final String error;
  final Function(Property) onRemove;
  final VoidCallback onRefresh;

  const PropertyTab({
    super.key,
    required this.properties,
    required this.isLoading,
    required this.error,
    required this.onRemove,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return LayoutBuilder(
        builder: (context, constraints) => GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: AppDimens.responsiveGridForWidth(
            context,
            constraints.maxWidth,
            minTileWidth: 170,
            baseAspectRatio: 0.74,
          ),
          itemCount: 6,
          itemBuilder: (_, __) => const SkeletonPropertyCard(),
        ),
      );
    }

    if (error.isNotEmpty) {
      return ErrorStateView(
        message: error,
        onRetry: onRefresh,
      );
    }

    if (properties.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: EmptyStateView(
          icon: FeatherIcons.bookmark,
          title: 'No saved properties yet',
          subtitle:
              'Bookmark listings while exploring to keep track of them here.',
          actionLabel: 'Explore Properties',
          onAction: () => AppNavigator.push(
            context,
            const SearchScreen(),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) => GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: AppDimens.responsiveGridForWidth(
          context,
          constraints.maxWidth,
          minTileWidth: 170,
          baseAspectRatio: 0.74,
        ),
        itemCount: properties.length,
        itemBuilder: (_, index) {
          final property = properties[index];
          return PropertySummaryCard(
            property: property,
            onRemove: onRemove,
            showRemoveIcon: true,
          );
        },
      ),
    );
  }
}
