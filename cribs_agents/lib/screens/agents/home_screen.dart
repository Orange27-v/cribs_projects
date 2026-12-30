import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/provider/agent_provider.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/segmented_pill_bar.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../dashboard/dashboard_screen.dart';
import 'map_home_screen.dart';

/// Root Agent workspace tab holding User-App-aligned [AgentHomeHeaderBar],
/// live client map / earnings dashboard, and docked [SegmentedPillBar].
class HomeScreen extends StatefulWidget {
  final double userLatitude;
  final double userLongitude;

  const HomeScreen({
    super.key,
    required this.userLatitude,
    required this.userLongitude,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      MapHomeScreen(
        initialLatitude: widget.userLatitude,
        initialLongitude: widget.userLongitude,
      ),
      const DashboardScreen(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    String? area;
    try {
      area = context.select<AgentProvider, String?>((p) => p.agent?.area);
    } catch (_) {
      area = null;
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            AgentHomeHeaderBar(area: area),
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.fromLTRB(
                AppDimens.screenPaddingH,
                6,
                AppDimens.screenPaddingH,
                10,
              ),
              child: SegmentedPillBar(
                items: const [
                  SegmentTabItem(
                    label: 'Active Clients',
                    icon: FeatherIcons.mapPin,
                  ),
                  SegmentTabItem(
                    label: 'My Dashboard',
                    icon: FeatherIcons.barChart2,
                  ),
                ],
                selectedIndex: _selectedIndex,
                onChanged: (idx) => setState(() => _selectedIndex = idx),
              ),
            ),
            const Divider(height: 0.5, thickness: 0.5),
            Expanded(
              child: IndexedStack(
                index: _selectedIndex,
                children: _screens,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
