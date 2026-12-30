import 'package:flutter/material.dart';

import '../../widgets/app_header_bar.dart';

/// Forwarding wrapper to unified [AppHeaderBar].
class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final bool showBackButton;
  final List<Widget>? actions;
  final VoidCallback? onCalendarPressed;
  final VoidCallback? onNotificationPressed;

  const CustomAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.showBackButton = true,
    this.actions,
    this.onCalendarPressed,
    this.onNotificationPressed,
  });

  @override
  Widget build(BuildContext context) {
    return AppHeaderBar(
      title: title,
      subtitle: subtitle,
      showBack: showBackButton,
      actions: actions ??
          [
            HeaderScheduleNotificationActions(
              onCalendarPressed: onCalendarPressed,
              onNotificationPressed: onNotificationPressed,
            ),
          ],
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(subtitle != null ? 68 : 58);
}
