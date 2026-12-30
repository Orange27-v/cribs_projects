import 'package:flutter/material.dart';

import 'package:cribs_arena/widgets/shimmer_box.dart';

/// Delegates to shared [SkeletonPropertyCard].
class PropertySummaryCardSkeleton extends StatelessWidget {
  const PropertySummaryCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const SkeletonPropertyCard();
}
