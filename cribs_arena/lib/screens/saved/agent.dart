import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/navigation/app_navigator.dart';
import 'package:cribs_arena/models/agent.dart';
import 'package:cribs_arena/screens/agents/agent_card.dart';
import 'package:cribs_arena/screens/search/search_screen.dart';
import 'package:cribs_arena/widgets/shimmer_box.dart';
import 'package:cribs_arena/widgets/state_views.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

class AgentTab extends StatelessWidget {
  final List<Agent> agents;
  final bool isLoading;
  final String error;
  final Function(Agent)? onRemove;
  final VoidCallback onRefresh;

  const AgentTab({
    super.key,
    this.agents = const [],
    this.isLoading = false,
    this.error = '',
    this.onRemove,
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
            minTileWidth: 165,
            baseAspectRatio: 0.78,
          ),
          itemCount: 6,
          itemBuilder: (_, __) => const SkeletonAgentCard(),
        ),
      );
    }

    if (error.isNotEmpty) {
      return ErrorStateView(
        message: error,
        onRetry: onRefresh,
      );
    }

    if (agents.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: EmptyStateView(
          icon: FeatherIcons.users,
          title: 'No saved agents yet',
          subtitle: 'Connect with verified agents and bookmark your favorites.',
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
          minTileWidth: 165,
          baseAspectRatio: 0.78,
        ),
        itemCount: agents.length,
        itemBuilder: (_, index) {
          final agent = agents[index];
          return AgentCard(
            agent: agent,
            backgroundColor: AppColors.agentCardTint,
            showRemoveIcon: onRemove != null,
            onRemove: onRemove != null ? () => onRemove!(agent) : null,
          );
        },
      ),
    );
  }
}
