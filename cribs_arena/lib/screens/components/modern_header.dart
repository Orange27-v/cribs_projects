import 'package:flutter/material.dart';

import '../../widgets/app_header_bar.dart';

/// Forwarding wrapper to unified [AppHeaderBar].
class ModernHeader extends StatelessWidget {
  final String title;
  final VoidCallback onCalendarPressed;
  final VoidCallback onNotificationPressed;

  const ModernHeader({
    super.key,
    required this.title,
    required this.onCalendarPressed,
    required this.onNotificationPressed,
  });

  @override
  Widget build(BuildContext context) {
    return AppHeaderBar(
      title: title,
      showBack: false,
      actions: [
        HeaderScheduleNotificationActions(
          onCalendarPressed: onCalendarPressed,
          onNotificationPressed: onNotificationPressed,
        ),
      ],
    );
  }
}
