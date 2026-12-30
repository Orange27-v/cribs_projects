import 'dart:async';

import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/exceptions/network_exception.dart';
import 'package:cribs_arena/models/notification_model.dart';
import 'package:cribs_arena/services/auth_service.dart';
import 'package:cribs_arena/services/notification_service.dart';
import 'package:cribs_arena/utils/snackbar_helper.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/content_card.dart';
import 'package:cribs_arena/widgets/settings_kit.dart';
import 'package:cribs_arena/widgets/state_views.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flash/flash.dart';
import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;

/// Visual icon and semantic color mapping per backend notification type.
class NotificationVisualStyle {
  final IconData icon;
  final Color color;
  final String label;

  const NotificationVisualStyle({
    required this.icon,
    required this.color,
    required this.label,
  });

  static NotificationVisualStyle fromType(String rawType) {
    switch (rawType.trim().toLowerCase()) {
      case 'chat':
      case 'new_message':
        return const NotificationVisualStyle(
          icon: FeatherIcons.messageCircle,
          color: AppColors.info,
          label: 'Message',
        );
      case 'booking_confirmed':
      case 'inspection_confirmed':
      case 'inspection_completed':
        return const NotificationVisualStyle(
          icon: FeatherIcons.checkCircle,
          color: AppColors.success,
          label: 'Confirmed',
        );
      case 'payment_successful':
      case 'payment_confirmation':
      case 'payment_received':
      case 'wallet_deposit':
        return const NotificationVisualStyle(
          icon: FeatherIcons.creditCard,
          color: Color(0xFF059669),
          label: 'Payment',
        );
      case 'inspection_cancelled':
      case 'booking_cancelled':
      case 'payment_failed':
        return const NotificationVisualStyle(
          icon: FeatherIcons.xCircle,
          color: AppColors.danger,
          label: 'Cancelled',
        );
      case 'inspection_rescheduled':
        return const NotificationVisualStyle(
          icon: FeatherIcons.clock,
          color: AppColors.warning,
          label: 'Rescheduled',
        );
      case 'booking_update':
      case 'inspection_update':
      case 'new_booking_request':
        return const NotificationVisualStyle(
          icon: FeatherIcons.calendar,
          color: AppColors.primary,
          label: 'Booking',
        );
      case 'new_listing':
      case 'property_update':
        return const NotificationVisualStyle(
          icon: FeatherIcons.home,
          color: Color(0xFF7C3AED),
          label: 'Listing',
        );
      case 'nin':
      case 'bvn':
      case 'vnin':
      case 'verification':
        return const NotificationVisualStyle(
          icon: FeatherIcons.shield,
          color: Color(0xFF0D9488),
          label: 'Verification',
        );
      case 'subscription':
      case 'agent_subscription':
      case 'preferences_updated':
      default:
        return const NotificationVisualStyle(
          icon: FeatherIcons.bell,
          color: Color(0xFFD97706),
          label: 'Alert',
        );
    }
  }
}

class NotificationsScreen extends StatefulWidget {
  final NotificationService? notificationService;
  final String? authToken;

  const NotificationsScreen({
    super.key,
    this.notificationService,
    this.authToken,
  });

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final NotificationService _notificationService;
  final AuthService _authService = AuthService();
  final ScrollController _scrollController = ScrollController();

  Stream<List<NotificationModel>>? _notificationsStream;
  String? _errorMessage;
  String? _token;
  bool _isMarkingAll = false;

  @override
  void initState() {
    super.initState();
    _notificationService = widget.notificationService ?? NotificationService();
    _scrollController.addListener(_onScroll);
    _initializeStream();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 220 &&
        _notificationService.hasMore &&
        !_notificationService.isLoadingMore) {
      _notificationService.loadMoreNotifications().then((_) {
        if (mounted) setState(() {});
      });
    }
  }

  Future<void> _initializeStream() async {
    final token = widget.authToken ?? await _authService.getToken();
    if (!mounted) return;
    if (token == null || token.isEmpty) {
      setState(() => _errorMessage = 'Please sign in to view notifications.');
    } else {
      _notificationService.setAuthToken(token);
      setState(() {
        _token = token;
        _errorMessage = null;
        _notificationsStream = _notificationService.getNotificationsStream();
      });
    }
  }

  Future<void> _markAllNotificationsAsRead() async {
    if (_token == null || _isMarkingAll) return;
    setState(() => _isMarkingAll = true);
    final result = await _notificationService.markAllAsRead();
    if (!mounted) return;
    setState(() => _isMarkingAll = false);
    if (result.isError) {
      SnackbarHelper.showError(
        context,
        result.error?.message ?? 'Failed to mark notifications as read.',
        position: FlashPosition.bottom,
      );
    }
  }

  Future<void> _handleRefresh() async {
    if (_token != null) {
      await _notificationService.fetchLatestNotifications();
    }
  }

  Future<void> _markAsRead(String notificationId) async {
    if (_token == null) return;
    final result =
        await _notificationService.markNotificationAsRead(notificationId);
    if (mounted && result.isError) {
      SnackbarHelper.showError(
        context,
        result.error?.message ?? 'Failed to mark as read.',
        position: FlashPosition.bottom,
      );
    }
  }

  String _getDateGroup(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final target = DateTime(date.year, date.month, date.day);

    if (target == today) return 'Today';
    if (target == yesterday) return 'Yesterday';
    return '${target.day}/${target.month}/${target.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: StreamBuilder<List<NotificationModel>>(
        stream: _notificationsStream,
        builder: (context, snapshot) {
          final notifications = snapshot.data ?? const <NotificationModel>[];
          final unreadCount = notifications.where((n) => !n.isRead).length;

          return Column(
            children: [
              AppHeaderBar(
                title: 'Notifications',
                subtitle: unreadCount > 0 ? '$unreadCount unread' : null,
                actions: [
                  if (unreadCount > 0)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: TextButton(
                        onPressed:
                            _isMarkingAll ? null : _markAllNotificationsAsRead,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          backgroundColor: AppColors.primaryLight,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppDimens.radiusPill),
                          ),
                        ),
                        child: Text(
                          _isMarkingAll ? 'Updating...' : 'Mark all read',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: _handleRefresh,
                  child: _buildBody(snapshot, notifications),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBody(
    AsyncSnapshot<List<NotificationModel>> snapshot,
    List<NotificationModel> notifications,
  ) {
    if (_errorMessage != null) {
      return ErrorStateView(
        message: _errorMessage!,
        onRetry: _initializeStream,
      );
    }

    if (snapshot.connectionState == ConnectionState.waiting &&
        !snapshot.hasData) {
      return const LoadingIndicatorView();
    }

    if (snapshot.hasError) {
      final err = snapshot.error is NetworkException
          ? (snapshot.error as NetworkException).message
          : snapshot.error.toString();
      return ErrorStateView(
        message: err,
        onRetry: _initializeStream,
      );
    }

    if (notifications.isEmpty) {
      return EmptyStateView(
        icon: FeatherIcons.bell,
        title: 'No notifications yet',
        subtitle:
            'Updates about bookings, messages, and alerts will appear here.',
        actionLabel: 'Back',
        onAction: () => Navigator.of(context).pop(),
      );
    }

    final grouped = <String, List<NotificationModel>>{};
    for (final n in notifications) {
      grouped.putIfAbsent(_getDateGroup(n.createdAt), () => []).add(n);
    }

    final sortedGroups = grouped.entries.toList()
      ..sort((a, b) {
        if (a.key == 'Today') return -1;
        if (b.key == 'Today') return 1;
        if (a.key == 'Yesterday') return -1;
        if (b.key == 'Yesterday') return 1;
        return b.value.first.createdAt.compareTo(a.value.first.createdAt);
      });

    return ListView(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimens.adaptiveScreenInsets(context),
      children: [
        for (final entry in sortedGroups) ...[
          SectionLabel(text: entry.key),
          const SizedBox(height: 6),
          ContentCard(
            padding: EdgeInsets.zero,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (int i = 0; i < entry.value.length; i++) ...[
                  _NotificationRow(
                    notification: entry.value[i],
                    visualStyle:
                        NotificationVisualStyle.fromType(entry.value[i].type),
                    onTap: () {
                      if (!entry.value[i].isRead) {
                        _markAsRead(entry.value[i].id);
                      }
                    },
                  ),
                  if (i < entry.value.length - 1)
                    const Divider(height: 0.5, thickness: 0.5),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (_notificationService.isLoadingMore)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: LoadingIndicatorView(),
          ),
      ],
    );
  }
}

class _NotificationRow extends StatelessWidget {
  final NotificationModel notification;
  final NotificationVisualStyle visualStyle;
  final VoidCallback onTap;

  const _NotificationRow({
    required this.notification,
    required this.visualStyle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final unread = !notification.isRead;
    return Material(
      color: unread
          ? visualStyle.color.withValues(alpha: 0.06)
          : AppColors.surface,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconTile(icon: visualStyle.icon, tone: visualStyle.color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (unread)
                          Container(
                            width: 7,
                            height: 7,
                            margin: const EdgeInsets.only(right: 6),
                            decoration: BoxDecoration(
                              color: visualStyle.color,
                              shape: BoxShape.circle,
                            ),
                          ),
                        Expanded(
                          child: Text(
                            notification.title,
                            style: AppTextStyles.h3.copyWith(
                              fontSize: 13.5,
                              fontWeight:
                                  unread ? FontWeight.w700 : FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          timeago.format(notification.createdAt),
                          style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      notification.body,
                      style: AppTextStyles.bodySmall.copyWith(
                        height: 1.4,
                        color: unread
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: visualStyle.color.withValues(alpha: 0.1),
                        borderRadius:
                            BorderRadius.circular(AppDimens.radiusPill),
                      ),
                      child: Text(
                        visualStyle.label,
                        style: AppTextStyles.caption.copyWith(
                          color: visualStyle.color,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
