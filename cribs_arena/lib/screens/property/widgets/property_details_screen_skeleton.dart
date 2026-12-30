import 'package:flutter/material.dart';

import 'package:cribs_arena/widgets/shimmer_box.dart';

/// Delegates to shared [SkeletonPropertyDetails].
class PropertyDetailsScreenSkeleton extends StatelessWidget {
  const PropertyDetailsScreenSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const SkeletonPropertyDetails();
}
