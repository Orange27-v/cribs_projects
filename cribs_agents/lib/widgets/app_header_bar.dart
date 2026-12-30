import 'dart:async';

import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_dimens.dart';
import '../core/constants/app_text_styles.dart';
import '../core/navigation/app_navigator.dart';
import '../provider/agent_provider.dart';
import '../screens/notification/notification_screen.dart';
import '../screens/schedule/schedule_screen.dart';
import '../services/agent_inspection_service.dart';
import '../services/agent_notification_service.dart';

/// Unified header bar for tab roots, pushed subpages, and Scaffold.appBar slots.
class AppHeaderBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final Widget? titleWidget;
  final String? subtitle;
  final bool showBack;
  final IconData leadingIcon;
  final Widget? leading;
  final VoidCallback? onBack;
  final bool showScheduleAndNotifications;
  final bool showBottomBorder;
  final bool centerTitle;
  final List<Widget>? actions;
  final Widget? bottom;
  final Color? backgroundColor;

  const AppHeaderBar({
    super.key,
    this.title = '',
    this.titleWidget,
    this.subtitle,
    this.showBack = true,
    this.leadingIcon = FeatherIcons.arrowLeft,
    this.leading,
    this.onBack,
    this.showScheduleAndNotifications = false,
    this.showBottomBorder = true,
    this.centerTitle = false,
    this.actions,
    this.bottom,
    this.backgroundColor,
  });

  @override
  Size get preferredSize {
    final hasSubtitle = subtitle != null && subtitle!.isNotEmpty;
    // Allocate enough height for 48px Material action controls, 12px vertical padding,
    // and the 0.5px bottom border without overflowing inside Scaffold.appBar.
    final baseHeight = hasSubtitle ? 68.0 : 62.0;
    final bottomHeight = bottom is PreferredSizeWidget
        ? (bottom as PreferredSizeWidget).preferredSize.height
        : (bottom != null ? 54.0 : 0.0);
    return Size.fromHeight(baseHeight + bottomHeight);
  }

  @override
  Widget build(BuildContext context) {
    final surfaceColor = backgroundColor ?? AppColors.surface;
    final hasSubtitle = subtitle != null && subtitle!.isNotEmpty;
    final Widget? effectiveLeading = leading ??
        (showBack
            ? IconButton(
                onPressed: onBack ?? () => AppNavigator.safePop(context),
                style: IconButton.styleFrom(
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  minimumSize: const Size(40, 40),
                  fixedSize: const Size(40, 40),
                  padding: EdgeInsets.zero,
                ),
                constraints: const BoxConstraints(
                  minWidth: 40,
                  minHeight: 40,
                ),
                padding: EdgeInsets.zero,
                icon: Icon(
                  leadingIcon,
                  size: 20,
                  color: AppColors.textPrimary,
                ),
                tooltip: leadingIcon == FeatherIcons.x ? 'Close' : 'Back',
              )
            : null);

    final hasLeading = effectiveLeading != null;
    final hasActions = (actions != null && actions!.isNotEmpty) ||
        showScheduleAndNotifications;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: surfaceColor,
          border: showBottomBorder
              ? const Border(
                  bottom: BorderSide(
                    color: AppColors.border,
                    width: AppDimens.borderWidth,
                  ),
                )
              : null,
        ),
        child: SafeArea(
          bottom: false,
          child: MediaQuery.withClampedTextScaling(
            minScaleFactor: 0.85,
            maxScaleFactor: 1.2,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: hasSubtitle ? 60.0 : 54.0,
                  ),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      hasLeading ? 8 : AppDimens.screenPaddingH,
                      6,
                      AppDimens.screenPaddingH,
                      6,
                    ),
                    child: Row(
                      children: [
                        if (hasLeading) ...[
                          effectiveLeading,
                          const SizedBox(width: 2),
                        ],
                        Expanded(
                          child: titleWidget ??
                              Column(
                                crossAxisAlignment: centerTitle
                                    ? CrossAxisAlignment.center
                                    : CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    title,
                                    style: AppTextStyles.headerTitle.copyWith(
                                      fontSize: showBack ? 19 : 22,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (hasSubtitle) ...[
                                    const SizedBox(height: 1),
                                    Text(
                                      subtitle!,
                                      style: AppTextStyles.headerSubtitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ],
                              ),
                        ),
                        if (hasActions) const SizedBox(width: 8),
                        if (actions != null)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: actions!,
                          ),
                        if (actions != null && showScheduleAndNotifications)
                          const SizedBox(width: 6),
                        if (showScheduleAndNotifications)
                          const HeaderScheduleNotificationActions(),
                        if (centerTitle && hasLeading && !hasActions)
                          const SizedBox(width: 26),
                      ],
                    ),
                  ),
                ),
                if (bottom != null) bottom!,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Unified dashboard header shown at the top of Agent tabs.
class AgentHomeHeaderBar extends StatelessWidget {
  final String? area;
  final VoidCallback? onCalendarPressed;
  final VoidCallback? onNotificationPressed;

  const AgentHomeHeaderBar({
    super.key,
    this.area,
    this.onCalendarPressed,
    this.onNotificationPressed,
  });

  @override
  Widget build(BuildContext context) {
    String? providerArea;
    try {
      providerArea =
          context.select<AgentProvider, String?>((p) => p.agent?.area);
    } catch (_) {
      providerArea = null;
    }
    final effectiveArea = (area != null && area!.isNotEmpty)
        ? area!
        : (providerArea != null && providerArea.isNotEmpty ? providerArea : '');
    final locationLabel =
        effectiveArea.isNotEmpty ? '$effectiveArea, Nigeria' : 'Nigeria';

    return AppHeaderBar(
      showBack: false,
      showBottomBorder: false,
      titleWidget: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.16),
                width: AppDimens.borderWidth,
              ),
            ),
            padding: const EdgeInsets.all(6),
            child: Image.asset('assets/images/location_icon.png'),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Cribs Agents',
                  style: AppTextStyles.headerTitle.copyWith(fontSize: 19),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  locationLabel,
                  style: AppTextStyles.headerSubtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        HeaderScheduleNotificationActions(
          onCalendarPressed: onCalendarPressed,
          onNotificationPressed: onNotificationPressed,
        ),
      ],
    );
  }
}

/// Shared schedule + notifications circular icon buttons with live count badges.
class HeaderScheduleNotificationActions extends StatefulWidget {
  final VoidCallback? onCalendarPressed;
  final VoidCallback? onNotificationPressed;

  const HeaderScheduleNotificationActions({
    super.key,
    this.onCalendarPressed,
    this.onNotificationPressed,
  });

  @override
  State<HeaderScheduleNotificationActions> createState() =>
      _HeaderScheduleNotificationActionsState();
}

class _HeaderScheduleNotificationActionsState
    extends State<HeaderScheduleNotificationActions> {
  final AgentInspectionService _inspectionService = AgentInspectionService();
  final AgentNotificationService _notificationService =
      AgentNotificationService();

  late Stream<int> _unreadCountStream;
  int _upcomingCount = 0;
  Timer? _upcomingTimer;

  @override
  void initState() {
    super.initState();
    _unreadCountStream =
        _notificationService.getUnreadNotificationsCountStream();
    _refreshUpcomingCount();
    // Refresh upcoming count every 60s instead of hammering every 5s.
    _upcomingTimer = Timer.periodic(
      const Duration(seconds: 60),
      (_) => _refreshUpcomingCount(),
    );
  }

  Future<void> _refreshUpcomingCount() async {
    try {
      final count = await _inspectionService.getUpcomingCount();
      if (mounted) {
        setState(() => _upcomingCount = count);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _upcomingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        HeaderCircleAction(
          icon: FeatherIcons.calendar,
          count: _upcomingCount,
          tooltip: 'Schedule',
          onPressed: widget.onCalendarPressed ??
              () async {
                await AppNavigator.push(context, const MyScheduleScreen());
                _refreshUpcomingCount();
              },
        ),
        const SizedBox(width: 6),
        StreamBuilder<int>(
          stream: _unreadCountStream,
          initialData: 0,
          builder: (context, snapshot) {
            return HeaderCircleAction(
              icon: FeatherIcons.bell,
              count: snapshot.data ?? 0,
              tooltip: 'Notifications',
              onPressed: widget.onNotificationPressed ??
                  () async {
                    await AppNavigator.push(
                      context,
                      const NotificationScreen(),
                    );
                    _notificationService.getUnreadCount();
                  },
            );
          },
        ),
      ],
    );
  }
}

/// Compact circular action button for AppHeaderBar with optional filled state and badge.
class HeaderCircleAction extends StatelessWidget {
  final IconData icon;
  final int count;
  final VoidCallback onPressed;
  final bool filled;
  final String? tooltip;

  const HeaderCircleAction({
    super.key,
    required this.icon,
    required this.onPressed,
    this.count = 0,
    this.filled = false,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final button = InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.all(8.5),
            decoration: BoxDecoration(
              color: filled ? AppColors.primary : AppColors.surfaceSubtle,
              shape: BoxShape.circle,
              border: filled
                  ? null
                  : Border.all(
                      color: AppColors.border,
                      width: AppDimens.borderWidth,
                    ),
            ),
            child: Icon(
              icon,
              size: 17,
              color: filled ? AppColors.textInverse : AppColors.primary,
            ),
          ),
          if (count > 0)
            Positioned(
              top: -3,
              right: -3,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.surface, width: 1.5),
                ),
                constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
                child: Center(
                  child: Text(
                    count > 99 ? '99+' : '$count',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textInverse,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    if (tooltip != null && tooltip!.isNotEmpty) {
      return Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}
