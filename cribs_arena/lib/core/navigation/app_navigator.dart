import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Centralized safe navigation helpers modeled after Sendalli's AppNavigator.
class AppNavigator {
  AppNavigator._();

  static void safePop<T>(
    BuildContext context, {
    Widget? fallbackScreen,
    T? result,
  }) {
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop<T>(result);
    } else if (fallbackScreen != null) {
      nav.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => fallbackScreen),
        (route) => false,
      );
    }
  }

  static Future<T?> push<T>(BuildContext context, Widget screen) {
    return Navigator.of(context).push<T>(
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  static Future<T?> replaceAll<T>(BuildContext context, Widget screen) {
    return Navigator.of(context).pushAndRemoveUntil<T>(
      MaterialPageRoute(builder: (_) => screen),
      (route) => false,
    );
  }

  static void exitApp() {
    SystemNavigator.pop();
  }
}
