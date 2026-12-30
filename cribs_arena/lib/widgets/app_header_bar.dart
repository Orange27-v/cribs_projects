import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_dimens.dart';
import '../core/constants/app_text_styles.dart';
import '../core/navigation/app_navigator.dart';
import '../provider/user_provider.dart';
import '../screens/notification/notifications_screen.dart';
import '../screens/schedule/schedule_screen.dart';
import '../services/inspection_service.dart';
import '../services/notification_service.dart';
import '../services/user_auth_service.dart';

/// Unified header bar for tab roots, pushed subpages, and Scaffold.appBar slots.
/// Handles status bar contrast, safe-area insets, hairline border, and consistent
/// vertical rhythm whether placed inside `Scaffold.appBar` or a `Column` body.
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
    final baseHeight = hasSubtitle ? 64.0 : 58.0;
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
    final hasActions =
        (actions != null && actions!.isNotEmpty) || showScheduleAndNotifications;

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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: hasSubtitle ? 63.0 : 57.0,
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    hasLeading ? 8 : AppDimens.screenPaddingH,
                    8,
                    AppDimens.screenPaddingH,
                    8,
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
                      if (actions != null) ...actions!,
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
    );
  }
}

/// Unified dashboard header shown at the top of the Discover tab.
class HomeHeaderBar extends StatelessWidget {
  final String? area;
  final VoidCallback? onCalendarPressed;
  final VoidCallback? onNotificationPressed;

  const HomeHeaderBar({
    super.key,
    this.area,
    this.onCalendarPressed,
    this.onNotificationPressed,
  });

  @override
  Widget build(BuildContext context) {
    final providerArea = context.select<UserProvider, String?>((p) => p.area);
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
                  'Cribs Arena',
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
  final InspectionService _inspectionService = InspectionService();
  final NotificationService _notificationService = NotificationService();
  final UserAuthService _userAuthService = UserAuthService();

  Stream<int>? _unreadCountStream;
  late final Stream<int> _inspectionsCountStream;

  @override
  void initState() {
    super.initState();
    _inspectionsCountStream =
        _inspectionService.getUpcomingInspectionsCountStream();
    _initNotifications();
  }

  Future<void> _initNotifications() async {
    try {
      final token = await _userAuthService.getToken();
      if (!mounted) return;
      setState(() {
        _unreadCountStream =
            _notificationService.getUnreadNotificationsCountStream();
      });
      if (token != null) {
        _notificationService.setAuthToken(token);
        _notificationService.fetchLatestUnreadCount();
      }
    } catch (_) {
      // Safe fallback in test or offline environments.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        StreamBuilder<int>(
          stream: _inspectionsCountStream,
          initialData: 0,
          builder: (context, snapshot) {
            return _CircleBadgeAction(
              icon: FeatherIcons.calendar,
              count: snapshot.data ?? 0,
              onPressed: widget.onCalendarPressed ??
                  () => AppNavigator.push(context, const MyScheduleScreen()),
            );
          },
        ),
        const SizedBox(width: 8),
        StreamBuilder<int>(
          stream: _unreadCountStream,
          initialData: 0,
          builder: (context, snapshot) {
            return _CircleBadgeAction(
              icon: FeatherIcons.bell,
              count: snapshot.data ?? 0,
              onPressed: widget.onNotificationPressed ??
                  () => AppNavigator.push(context, const NotificationsScreen()),
            );
          },
        ),
      ],
    );
  }
}

class _CircleBadgeAction extends StatelessWidget {
  final IconData icon;
  final int count;
  final VoidCallback onPressed;

  const _CircleBadgeAction({
    required this.icon,
    required this.count,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.all(8.5),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.border,
                width: AppDimens.borderWidth,
              ),
            ),
            child: Icon(
              icon,
              size: 18,
              color: AppColors.primary,
            ),
          ),
          if (count > 0)
            Positioned(
              top: -3,
              right: -3,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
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
  }
}
