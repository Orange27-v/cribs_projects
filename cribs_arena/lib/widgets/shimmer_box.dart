import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_dimens.dart';

/// Unified subtle shimmer block styled for Cribs Arena's flat design system
/// with zero third-party dependency overhead.
class ShimmerBox extends StatelessWidget {
  final double? width;
  final double height;
  final BorderRadius? borderRadius;

  const ShimmerBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius,
  });

  const ShimmerBox.circle({
    super.key,
    required double size,
  })  : width = size,
        height = size,
        borderRadius = const BorderRadius.all(Radius.circular(999));

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius:
            borderRadius ?? BorderRadius.circular(AppDimens.radiusSmall),
      ),
    );
  }
}

/// Shared skeleton for [PropertySummaryCard] grid and carousel items.
class SkeletonPropertyCard extends StatelessWidget {
  const SkeletonPropertyCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimens.radius),
        border: Border.all(
          color: AppColors.border,
          width: AppDimens.borderWidth,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1.55,
            child: ShimmerBox(
              height: double.infinity,
              borderRadius: BorderRadius.zero,
            ),
          ),
          Padding(
            padding: EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerBox(width: 90, height: 14),
                SizedBox(height: 6),
                ShimmerBox(width: 140, height: 12),
                SizedBox(height: 6),
                ShimmerBox(width: 110, height: 10),
                SizedBox(height: 8),
                ShimmerBox(width: 120, height: 10),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared horizontal listing skeleton for [PropertyListItem].
class SkeletonPropertyRow extends StatelessWidget {
  const SkeletonPropertyRow({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimens.radius),
        border: Border.all(
          color: AppColors.border,
          width: AppDimens.borderWidth,
        ),
      ),
      padding: const EdgeInsets.all(10),
      child: const Row(
        children: [
          ShimmerBox(
            width: 104,
            height: double.infinity,
            borderRadius: BorderRadius.all(Radius.circular(8)),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ShimmerBox(width: 64, height: 16),
                SizedBox(height: 8),
                ShimmerBox(width: double.infinity, height: 13),
                SizedBox(height: 6),
                ShimmerBox(width: 100, height: 11),
                SizedBox(height: 10),
                ShimmerBox(width: 90, height: 13),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared agent card skeleton for horizontal carousels and agent grids.
class SkeletonAgentCard extends StatelessWidget {
  const SkeletonAgentCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimens.radius),
        border: Border.all(
          color: AppColors.border,
          width: AppDimens.borderWidth,
        ),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ShimmerBox.circle(size: 56),
          SizedBox(height: 10),
          ShimmerBox(width: 96, height: 13),
          SizedBox(height: 6),
          ShimmerBox(width: 72, height: 11),
          SizedBox(height: 8),
          ShimmerBox(width: 80, height: 26),
        ],
      ),
    );
  }
}

/// Shared skeleton for [FeaturedPropertyCard].
class SkeletonFeaturedCard extends StatelessWidget {
  const SkeletonFeaturedCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppDimens.carouselItemWidth(
        context,
        fraction: 0.80,
        minWidth: 240,
        maxWidth: 340,
      ),
      height: AppDimens.mediaHeight(
        context,
        fraction: 0.24,
        minHeight: 175,
        maxHeight: 230,
      ),
      margin: const EdgeInsets.only(right: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimens.radius),
        border: Border.all(
          color: AppColors.border,
          width: AppDimens.borderWidth,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ShimmerBox(
              width: double.infinity,
              height: double.infinity,
              borderRadius: BorderRadius.zero,
            ),
          ),
          Padding(
            padding: EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerBox(width: 150, height: 15),
                      SizedBox(height: 6),
                      ShimmerBox(width: 100, height: 12),
                    ],
                  ),
                ),
                SizedBox(width: 12),
                ShimmerBox(
                  width: 72,
                  height: 34,
                  borderRadius: BorderRadius.all(Radius.circular(999)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared skeleton for [PropertyDetailsScreen].
class SkeletonPropertyDetails extends StatelessWidget {
  const SkeletonPropertyDetails({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppDimens.screenPaddingH),
        child: ListView(
          children: [
            const Row(
              children: [
                ShimmerBox.circle(size: 38),
                SizedBox(width: 12),
                ShimmerBox(width: 160, height: 16),
              ],
            ),
            const SizedBox(height: 16),
            ShimmerBox(
              width: double.infinity,
              height: AppDimens.mediaHeight(
                context,
                fraction: 0.28,
                minHeight: 200,
                maxHeight: 300,
              ),
              borderRadius:
                  const BorderRadius.all(Radius.circular(AppDimens.radius)),
            ),
            const SizedBox(height: 18),
            const ShimmerBox(width: 220, height: 22),
            const SizedBox(height: 8),
            const ShimmerBox(width: 130, height: 20),
            const SizedBox(height: 16),
            const Row(
              children: [
                ShimmerBox(width: 76, height: 30),
                SizedBox(width: 8),
                ShimmerBox(width: 76, height: 30),
                SizedBox(width: 8),
                ShimmerBox(width: 76, height: 30),
              ],
            ),
            SizedBox(height: 20),
            ShimmerBox(width: double.infinity, height: 96),
          ],
        ),
      ),
    );
  }
}
