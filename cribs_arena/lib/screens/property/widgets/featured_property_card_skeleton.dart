import 'package:flutter/material.dart';

import 'package:cribs_arena/widgets/shimmer_box.dart';

/// Delegates to shared [SkeletonFeaturedCard].
class FeaturedPropertyCardSkeleton extends StatelessWidget {
  const FeaturedPropertyCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const SkeletonFeaturedCard();
}
