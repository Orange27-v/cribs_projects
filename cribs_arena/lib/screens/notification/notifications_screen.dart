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

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final NotificationService _notificationService = NotificationService();
  final AuthService _authService = AuthService();
  final ScrollController _scrollController = ScrollController();

  Stream<List<NotificationModel>>? _notificationsStream;
  String? _errorMessage;
  String? _token;

  @override
  void initState() {
    super.initState();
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
      _notificationService.loadMoreNotifications();
    }
  }

  Future<void> _initializeStream() async {
    final token = await _authService.getToken();
    if (!mounted) return;
    if (token == null) {
      setState(() => _errorMessage = 'Please sign in to view notifications.');
    } else {
      _notificationService.setAuthToken(token);
      setState(() {
        _token = token;
        _errorMessage = null;
        _notificationsStream = _notificationService.getNotificationsStream();
      });
      unawaited(_markAllNotificationsAsRead());
    }
  }

  Future<void> _markAllNotificationsAsRead() async {
    try {
      await _notificationService.markAllAsRead();
    } catch (_) {
      // Non-blocking background mark-as-read on entry.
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

  IconData _iconForType(String type) {
    switch (type) {
      case 'chat':
        return FeatherIcons.messageCircle;
      case 'booking_update':
      case 'inspection_update':
        return FeatherIcons.calendar;
      case 'new_listing':
        return FeatherIcons.home;
      default:
        return FeatherIcons.bell;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppHeaderBar(title: 'Notifications'),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _handleRefresh,
              child: StreamBuilder<List<NotificationModel>>(
                stream: _notificationsStream,
                builder: (context, snapshot) {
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

                  final notifications = snapshot.data ?? const [];
                  if (notifications.isEmpty) {
                    return EmptyStateView(
                      icon: Icons.notifications_none_rounded,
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
                      return b.value.first.createdAt
                          .compareTo(a.value.first.createdAt);
                    });

                  return ListView(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: AppDimens.screenInsets,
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
                                  icon: _iconForType(entry.value[i].type),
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
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationRow extends StatelessWidget {
  final NotificationModel notification;
  final IconData icon;
  final VoidCallback onTap;

  const _NotificationRow({
    required this.notification,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final unread = !notification.isRead;
    return Material(
      color: unread
          ? AppColors.primaryLight.withValues(alpha: 0.45)
          : AppColors.surface,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconTile(icon: icon, tone: AppColors.primary),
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
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                        Expanded(
                          child: Text(
                            notification.title,
                            style: AppTextStyles.h3.copyWith(fontSize: 13.5),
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
                      style: AppTextStyles.bodySmall.copyWith(height: 1.4),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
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
