import 'dart:async';
import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../provider/agent_provider.dart';
import '../../services/agent_inspection_service.dart';
import '../../services/agent_notification_service.dart';
import 'verification_banner.dart';

class AppHeaderContent extends StatefulWidget {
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
  State<AppHeaderContent> createState() => _AppHeaderContentState();
}

class _AppHeaderContentState extends State<AppHeaderContent> {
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
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(
              bottom: BorderSide(
                color: AppColors.border,
                width: AppDimens.borderWidth,
              ),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.only(
              left: 14.0,
              right: 14.0,
              top: widget.verticalPadding,
              bottom: widget.verticalPadding,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _LocationInfo(area: widget.area),
                Row(
                  children: [
                    _HeaderActionButton(
                      icon: FeatherIcons.calendar,
                      onPressed: widget.onCalendarPressed,
                      count: _upcomingInspectionsCount,
                    ),
                    const SizedBox(width: 8),
                    _HeaderActionButton(
                      icon: FeatherIcons.bell,
                      onPressed: widget.onNotificationPressed,
                      count: _unreadNotificationsCount,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const VerificationBanner(),
      ],
    );
  }
}

class _LocationInfo extends StatelessWidget {
  final String? area;
  const _LocationInfo({this.area});

  @override
  Widget build(BuildContext context) {
    return Consumer<AgentProvider>(
      builder: (context, agentProvider, child) {
        final agentArea = area ?? agentProvider.agent?.area;
        final locationText = (agentArea != null && agentArea.isNotEmpty)
            ? '$agentArea, Nigeria'
            : 'Nigeria';

        return Align(
          alignment: AlignmentDirectional.centerStart,
          child: Row(
            children: [
              Image.asset(
                'assets/images/location_icon.png',
                height: 40,
                width: 40,
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Cribs Agents',
                    style: AppTextStyles.h3.copyWith(fontSize: 19),
                  ),
                  Text(
                    locationText,
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HeaderActionButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final int? count;

  const _HeaderActionButton({
    required this.icon,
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
              icon,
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
