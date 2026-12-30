import 'package:flutter/material.dart';

import 'package:cribs_arena/widgets/shimmer_box.dart';

/// Delegates to shared [SkeletonPropertyRow].
class PropertyListItemSkeleton extends StatelessWidget {
  const PropertyListItemSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const SkeletonPropertyRow();
}
