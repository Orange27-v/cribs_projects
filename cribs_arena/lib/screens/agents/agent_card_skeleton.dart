import 'package:flutter/material.dart';

import 'package:cribs_arena/widgets/shimmer_box.dart';

/// Delegates to shared [SkeletonAgentCard] to avoid duplicate skeleton trees.
class AgentCardSkeleton extends StatelessWidget {
  const AgentCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const SkeletonAgentCard();
}
