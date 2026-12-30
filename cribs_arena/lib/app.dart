import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/navigation/app_navigator.dart';
import 'package:cribs_arena/core/theme/app_theme.dart';
import 'package:cribs_arena/main.dart' as app_main;
import 'package:cribs_arena/screens/chat/chat_list_screen.dart';
import 'package:cribs_arena/screens/main_layout.dart';
import 'package:cribs_arena/screens/no_internet/no_internet_screen.dart';
import 'package:cribs_arena/screens/notification/notifications_screen.dart';
import 'package:cribs_arena/screens/schedule/schedule_screen.dart';
import 'package:cribs_arena/screens/search/search_screen.dart';
import 'package:cribs_arena/screens/splash/splash_screen.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/state_views.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class CribsArenaApp extends StatelessWidget {
  final GlobalKey<NavigatorState> navigatorKey;

  const CribsArenaApp({super.key, required this.navigatorKey});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(360, 690),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MaterialApp(
          navigatorKey: navigatorKey,
          navigatorObservers: [app_main.routeObserver],
          title: 'Cribs Arena',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          builder: (context, child) => child ?? const SizedBox.shrink(),
          home: const SplashScreen(),
          routes: {
            '/chat': (context) => const ChatListScreen(),
            '/notifications': (context) => const NotificationsScreen(),
            '/no-internet': (context) => const NoInternetScreen(),
            '/booking_details': (context) => const MyScheduleScreen(),
            '/inspection_details': (context) => const MyScheduleScreen(),
            '/property_details': (context) => const SearchScreen(),
            '/transaction_details': (context) => const PlaceholderScreen(
                  title: 'Transactions',
                ),
          },
        );
      },
    );
  }
}

/// Clean fallback view for informational or deep-link routes.
class PlaceholderScreen extends StatelessWidget {
  final String title;

  const PlaceholderScreen({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          AppHeaderBar(title: title),
          Expanded(
            child: EmptyStateView(
              icon: FeatherIcons.layers,
              title: 'Your $title',
              subtitle:
                  'Any recent booking receipts or activity updates will appear here.',
              actionLabel: 'Go to Schedule',
              onAction: () =>
                  AppNavigator.replaceAll(context, const MainLayout()),
            ),
          ),
        ],
      ),
    );
  }
}
