import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

import 'package:cribs_arena/constants.dart';
import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/models/agent.dart';
import 'package:cribs_arena/screens/agents/agent_card.dart';
import 'package:cribs_arena/services/agent_service.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/shimmer_box.dart';
import 'package:cribs_arena/widgets/state_views.dart';
import 'package:cribs_arena/widgets/widgets.dart';

class AllAgentsScreen extends StatefulWidget {
  final double userLatitude;
  final double userLongitude;

  const AllAgentsScreen({
    super.key,
    required this.userLatitude,
    required this.userLongitude,
  });

  @override
  State<AllAgentsScreen> createState() => _AllAgentsScreenState();
}

class _AllAgentsScreenState extends State<AllAgentsScreen> {
  final AgentService _agentService = AgentService();

  List<Agent> _agents = [];
  List<Agent> _originalAgents = [];
  bool _isLoading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _fetchNearbyAgents();
  }

  Future<void> _fetchNearbyAgents() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = '';
    });

    try {
      final fetchedAgents = await _agentService.findNearbyAgents(
        widget.userLatitude,
        widget.userLongitude,
        50.0,
      );
      if (!mounted) return;
      setState(() {
        _agents = fetchedAgents;
        _originalAgents = fetchedAgents;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = getErrorMessage(e);
        _isLoading = false;
      });
    }
  }

  void _filterAgents(String query) {
    final q = query.trim().toLowerCase();
    setState(() {
      if (q.isEmpty) {
        _agents = _originalAgents;
      } else {
        _agents = _originalAgents
            .where((agent) =>
                agent.fullName.toLowerCase().contains(q) ||
                (agent.area?.toLowerCase().contains(q) ?? false))
            .toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppHeaderBar(title: 'Nearby Agents'),
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(
              AppDimens.screenPaddingH,
              10,
              AppDimens.screenPaddingH,
              12,
            ),
            child: TextField(
              onChanged: _filterAgents,
              style: AppTextStyles.bodyLarge,
              decoration: const InputDecoration(
                hintText: kSearchAgentHint,
                prefixIcon: Icon(FeatherIcons.search, size: 19),
              ),
            ),
          ),
          const Divider(height: 0.5, thickness: 0.5),
          Expanded(
            child: _isLoading
                ? LayoutBuilder(
                    builder: (context, constraints) => GridView.builder(
                      padding: AppDimens.adaptiveScreenInsets(context),
                      gridDelegate: AppDimens.responsiveGridForWidth(
                        context,
                        constraints.maxWidth -
                            (AppDimens.horizontalPadding(context) * 2),
                        minTileWidth: 165,
                        baseAspectRatio: 0.78,
                      ),
                      itemCount: 6,
                      itemBuilder: (_, __) => const SkeletonAgentCard(),
                    ),
                  )
                : _error.isNotEmpty
                    ? ErrorStateView(
                        message: _error,
                        onRetry: _fetchNearbyAgents,
                      )
                    : _agents.isEmpty
                        ? const EmptyStateView(
                            icon: FeatherIcons.users,
                            title: 'No agents found nearby',
                            subtitle: 'Try another search query or check back soon.',
                          )
                        : RefreshIndicator(
                            color: AppColors.primary,
                            onRefresh: _fetchNearbyAgents,
                            child: LayoutBuilder(
                              builder: (context, constraints) =>
                                  GridView.builder(
                                padding: AppDimens.adaptiveScreenInsets(context),
                                gridDelegate: AppDimens.responsiveGridForWidth(
                                  context,
                                  constraints.maxWidth -
                                      (AppDimens.horizontalPadding(context) *
                                          2),
                                  minTileWidth: 165,
                                  baseAspectRatio: 0.78,
                                ),
                                itemCount: _agents.length,
                                itemBuilder: (_, i) =>
                                    AgentCard(agent: _agents[i]),
                              ),
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
