import 'package:flutter/material.dart';

import '../../widgets/app_header_bar.dart';

/// Forwarding wrapper to unified [HomeHeaderBar].
class AppHeaderContent extends StatelessWidget {
  final double horizontalPadding;
  final double verticalPadding;
  final VoidCallback onNotificationPressed;
  final VoidCallback onCalendarPressed;
  final String? area;

  const AppHeaderContent({
    super.key,
    required this.horizontalPadding,
    required this.verticalPadding,
    required this.onNotificationPressed,
    required this.onCalendarPressed,
    this.area,
  });

  @override
  Widget build(BuildContext context) {
    return HomeHeaderBar(
      area: area,
      onCalendarPressed: onCalendarPressed,
      onNotificationPressed: onNotificationPressed,
    );
  }
}
