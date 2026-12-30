import 'dart:async';
import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/services/agent_inspection_service.dart';
import 'package:cribs_agents/services/agent_notification_service.dart';
import 'package:cribs_agents/widgets/settings_kit.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

class ModernHeader extends StatefulWidget {
  final String title;
  final VoidCallback? onCalendarPressed;
  final VoidCallback? onNotificationPressed;
  final List<Widget>? actions;
  final String? subtitle;
  final TextStyle? subtitleStyle;

  const ModernHeader({
    super.key,
    required this.title,
    this.onCalendarPressed,
    this.onNotificationPressed,
    this.actions,
    this.subtitle,
    this.subtitleStyle,
  });

  @override
  State<ModernHeader> createState() => _ModernHeaderState();
}

class _ModernHeaderState extends State<ModernHeader> {
  final AgentNotificationService _notificationService =
      AgentNotificationService();
  final AgentInspectionService _inspectionService = AgentInspectionService();

  int _upcomingInspectionsCount = 0;
  int _unreadNotificationsCount = 0;
  bool _isLoading = false;
  StreamSubscription<int>? _inspectionSubscription;
  StreamSubscription<int>? _notificationSubscription;

  @override
  void initState() {
    super.initState();
    _loadCounts();
    _setupStreams();
  }

  @override
  void dispose() {
    _inspectionSubscription?.cancel();
    _notificationSubscription?.cancel();
    super.dispose();
  }

  void _setupStreams() {
    _inspectionSubscription =
        _inspectionService.getUpcomingInspectionsCountStream().listen((count) {
      if (mounted) {
        setState(() {
          _upcomingInspectionsCount = count;
        });
      }
    });

    _notificationSubscription = _notificationService
        .getUnreadNotificationsCountStream()
        .listen((count) {
      if (mounted) {
        setState(() {
          _unreadNotificationsCount = count;
        });
      }
    });
  }

  Future<void> _loadCounts() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // Fetch both counts in parallel
      final results = await Future.wait([
        _inspectionService.getUpcomingCount(),
        _notificationService.getUnreadCount(),
      ]);

      if (mounted) {
        setState(() {
          _upcomingInspectionsCount = results[0];
          _unreadNotificationsCount = results[1];
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading counts: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(
            color: AppColors.border,
            width: AppDimens.borderWidth,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.title,
                  style: AppTextStyles.h2.copyWith(
                    fontSize: 22,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (widget.subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.subtitle!.contains('Plan:'))
                          const Icon(
                            FeatherIcons.star,
                            size: 13,
                            color: AppColors.warning,
                          ),
                        if (widget.subtitle!.contains('Plan:'))
                          const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            widget.subtitle!,
                            style: widget.subtitleStyle ??
                                AppTextStyles.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (widget.actions != null)
            Row(children: widget.actions!)
          else
            Row(
              children: [
                if (widget.onCalendarPressed != null)
                  _HeaderIconButton(
                    svgPath: 'assets/icons/calender.svg',
                    onPressed: widget.onCalendarPressed!,
                    count: _upcomingInspectionsCount,
                  ),
                if (widget.onCalendarPressed != null &&
                    widget.onNotificationPressed != null)
                  const SizedBox(width: 10),
                if (widget.onNotificationPressed != null)
                  _HeaderIconButton(
                    svgPath: 'assets/icons/notification.svg',
                    onPressed: widget.onNotificationPressed!,
                    count: _unreadNotificationsCount,
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final String svgPath;
  final VoidCallback onPressed;
  final int? count;

  const _HeaderIconButton({
    required this.svgPath,
    required this.onPressed,
    this.count,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.border,
                width: AppDimens.borderWidth,
              ),
            ),
            child: Icon(
              featherIconForAssetPath(svgPath),
              size: 18,
              color: AppColors.primary,
            ),
          ),
          if (count != null && count! > 0)
            Positioned(
              top: -4,
              right: -4,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.surface, width: 1.5),
                ),
                constraints: const BoxConstraints(
                  minWidth: 18,
                  minHeight: 18,
                ),
                child: Center(
                  child: Text(
                    count! > 99 ? '99+' : count.toString(),
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textInverse,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
