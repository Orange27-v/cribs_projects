import 'package:cribs_agents/core/theme/app_theme.dart';
import 'package:cribs_agents/screens/splash/splash_screen.dart';
import 'package:cribs_agents/screens/transactions/transactions_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';
import 'package:cribs_agents/provider/agent_provider.dart';
import 'package:cribs_agents/screens/chat/chat_list_screen.dart';
import 'package:cribs_agents/screens/notification/notification_screen.dart';
import 'package:cribs_agents/screens/chat/conversation.dart';
import 'package:cribs_agents/screens/transactions/transaction_details_screen.dart';
import 'package:cribs_agents/screens/schedule/schedule_screen.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/main.dart' as app_main;

class App extends StatefulWidget {
  final GlobalKey<NavigatorState>? navigatorKey;
  const App({super.key, this.navigatorKey});

  /// Resolves dynamic notification routes safely without throwing on missing arguments.
  static Route<dynamic>? buildOnGenerateRoute(RouteSettings settings) {
    final args = _extractRouteArgs(settings.arguments);

    if (settings.name == '/chat') {
      final conversationId = args['conversationId']?.toString() ?? '';
      if (conversationId.isEmpty) {
        return MaterialPageRoute(
          builder: (context) => const ChatListScreen(),
        );
      }
      return MaterialPageRoute(
        builder: (context) => ConversationScreen(
          conversationId: conversationId,
          otherParticipantId: args['otherParticipantId']?.toString() ??
              args['senderId']?.toString() ??
              '',
          participantName: args['participantName']?.toString() ??
              args['senderName']?.toString() ??
              'User',
          participantImageUrl: args['participantImageUrl']?.toString() ??
              args['senderImage']?.toString() ??
              '',
          initialMessage: args['initialMessage']?.toString(),
        ),
      );
    }

    if (settings.name == '/transaction_details') {
      final int transactionId =
          int.tryParse(args['transactionId']?.toString() ?? '') ??
              int.tryParse(args['id']?.toString() ?? '') ??
              0;
      if (transactionId <= 0) {
        return MaterialPageRoute(
          builder: (context) => const TransactionsScreen(),
        );
      }
      return MaterialPageRoute(
        builder: (context) => TransactionDetailsScreen(
          transactionId: transactionId,
          transactionTitle: args['transactionTitle']?.toString(),
        ),
      );
    }

    if (settings.name == '/inspection_details' ||
        settings.name == '/booking_details') {
      return MaterialPageRoute(
        builder: (context) => const MyScheduleScreen(),
      );
    }

    if (settings.name == '/property_details') {
      return MaterialPageRoute(
        builder: (context) =>
            const PlaceholderScreen(title: 'Property Details'),
      );
    }

    return null;
  }

  static Map<String, dynamic> _extractRouteArgs(Object? arguments) {
    if (arguments is Map<String, dynamic>) {
      return arguments;
    }
    if (arguments is Map) {
      return arguments.map(
        (key, value) => MapEntry(key.toString(), value),
      );
    }
    return const <String, dynamic>{};
  }

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AgentProvider()),
      ],
      child: ScreenUtilInit(
        designSize: const Size(360, 690),
        minTextAdapt: true,
        splitScreenMode: true,
        builder: (context, child) {
          return MaterialApp(
            navigatorKey: widget.navigatorKey,
            navigatorObservers: [app_main.routeObserver],
            title: 'Cribs Agents',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            home: const SplashScreen(),
            routes: {
              '/chat-list': (context) => const ChatListScreen(),
              '/notifications': (context) => const NotificationScreen(),
              '/wallet': (context) => const TransactionsScreen(),
              '/inspections': (context) => const MyScheduleScreen(),
            },
            onGenerateRoute: App.buildOnGenerateRoute,
          );
        },
      ),
    );
  }
}

class PlaceholderScreen extends StatelessWidget {
  final String title;
  const PlaceholderScreen({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppHeaderBar(title: title),
      body: Center(
        child: Text('This is the $title screen.'),
      ),
    );
  }
}
