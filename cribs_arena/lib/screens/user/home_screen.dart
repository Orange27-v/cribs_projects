import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/provider/user_provider.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/segmented_pill_bar.dart';
import 'map_home_screen.dart';
import 'my_feed_screen.dart';
import 'user_widgets/verification_banner.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentTabIndex = 0;
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _warmLocationPermission();
  }

  Future<void> _warmLocationPermission() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return;
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        await Geolocator.requestPermission();
      }
    } catch (_) {
      // MapHomeScreen and MyFeedScreen handle location fallbacks individually.
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onTabChanged(int index) {
    if (_currentTabIndex == index) return;
    setState(() => _currentTabIndex = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final area = context.select<UserProvider, String?>(
      (p) => p.user?['area'] as String?,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            HomeHeaderBar(area: area),
            const VerificationBanner(),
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
                    label: 'Explore Map',
                    icon: Icons.map_outlined,
                  ),
                  SegmentTabItem(
                    label: 'My Feed',
                    icon: Icons.explore_outlined,
                  ),
                ],
                selectedIndex: _currentTabIndex,
                onChanged: _onTabChanged,
              ),
            ),
            const Divider(height: 0.5, thickness: 0.5),
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (index) =>
                    setState(() => _currentTabIndex = index),
                physics: const NeverScrollableScrollPhysics(),
                children: const [
                  MapHomeScreen(),
                  MyFeedScreen(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
