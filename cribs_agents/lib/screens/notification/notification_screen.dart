import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/models/notification_model.dart';
import 'package:cribs_agents/services/agent_notification_service.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/settings_kit.dart';
import 'package:cribs_agents/widgets/shimmer_box.dart';
import 'package:cribs_agents/widgets/state_views.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;

/// Sendalli-flat Notifications center with colored Feather icon tiles per
/// alert category, optimistic single-tap mark-read, and "Mark all read" action.
class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  final AgentNotificationService _notificationService =
      AgentNotificationService();
  late final Stream<List<NotificationModel>> _notificationsStream;
  late final Stream<int> _unreadCountStream;

  @override
  void initState() {
    super.initState();
    _notificationsStream = _notificationService.getNotificationsStream();
    _unreadCountStream =
        _notificationService.getUnreadNotificationsCountStream();
  }

  Future<void> _handleRefresh() async {
    await _notificationService.fetchNotifications();
  }

  Future<void> _markAsRead(String notificationId) async {
    await _notificationService.markAsRead(notificationId);
  }

  Future<void> _markAllAsRead() async {
    await _notificationService.markAllAsRead();
  }

  String _getDateGroup(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final target = DateTime(date.year, date.month, date.day);

    if (target == today) return 'Today';
    if (target == yesterday) return 'Yesterday';
    return '${target.day}/${target.month}/${target.year}';
  }

  ({IconData icon, Color color}) _styleForType(String rawType) {
    final lower = rawType.toLowerCase();
    if (lower.contains('chat') || lower.contains('message')) {
      return (icon: FeatherIcons.messageCircle, color: const Color(0xFF0EA5E9));
    }
    if (lower.contains('booking') || lower.contains('inspection')) {
      return (icon: FeatherIcons.calendar, color: const Color(0xFF8B5CF6));
    }
    if (lower.contains('payment') ||
        lower.contains('wallet') ||
        lower.contains('withdraw')) {
      return (icon: FeatherIcons.dollarSign, color: AppColors.success);
    }
    if (lower.contains('verify') ||
        lower.contains('nin') ||
        lower.contains('bvn') ||
        lower.contains('kyc')) {
      return (icon: FeatherIcons.shield, color: const Color(0xFF6366F1));
    }
    if (lower.contains('property') || lower.contains('lead')) {
      return (icon: FeatherIcons.home, color: AppColors.warning);
    }
    return (icon: FeatherIcons.bell, color: AppColors.primary);
  }

  @override
  Widget build(BuildContext context) {
    final hPad = AppDimens.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppHeaderBar(
        title: 'Notifications',
        actions: [
          StreamBuilder<int>(
            stream: _unreadCountStream,
            initialData: 0,
            builder: (context, unreadSnap) {
              final unread = unreadSnap.data ?? 0;
              if (unread <= 0) return const SizedBox.shrink();
              return TextButton.icon(
                onPressed: _markAllAsRead,
                icon: const Icon(
                  FeatherIcons.checkCircle,
                  size: 15,
                  color: AppColors.primary,
                ),
                label: Text(
                  'Mark all ($unread)',
                  style: AppTextStyles.button.copyWith(
                    fontSize: 12.5,
                    color: AppColors.primary,
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: CustomRefreshIndicator(
        onRefresh: _handleRefresh,
        child: StreamBuilder<List<NotificationModel>>(
          stream: _notificationsStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return ListView.separated(
                padding: EdgeInsets.all(hPad),
                itemCount: 6,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, __) => const SkeletonListRow(),
              );
            }

            if (snapshot.hasError) {
              return ErrorStateView(
                message: snapshot.error.toString(),
                onRetry: _handleRefresh,
              );
            }

            final notifications = snapshot.data ?? [];
            if (notifications.isEmpty) {
              return ListView(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 64),
                    child: EmptyStateView(
                      icon: FeatherIcons.bell,
                      title: 'All Caught Up',
                      subtitle:
                          'Updates about client messages, bookings, payouts, and verification will appear here.',
                      actionLabel: 'Back to Dashboard',
                      onAction: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              );
            }

            final Map<String, List<NotificationModel>> grouped = {};
            for (final item in notifications) {
              final key = _getDateGroup(item.createdAt);
              grouped.putIfAbsent(key, () => []).add(item);
            }

            final sortedEntries = grouped.entries.toList()
              ..sort((a, b) {
                if (a.key == 'Today') return -1;
                if (b.key == 'Today') return 1;
                if (a.key == 'Yesterday') return -1;
                if (b.key == 'Yesterday') return 1;
                return b.value.first.createdAt.compareTo(a.value.first.createdAt);
              });

            return ListView(
              padding: EdgeInsets.all(hPad),
              children: [
                for (final entry in sortedEntries) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
                    child: Text(
                      entry.key.toUpperCase(),
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 11,
                        letterSpacing: 0.7,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  for (final n in entry.value) _buildItem(n),
                  const SizedBox(height: 12),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildItem(NotificationModel notification) {
    final isNew = !notification.isRead;
    final style = _styleForType(notification.type);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isNew ? AppColors.primaryLight : AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimens.radius),
        border: Border.all(
          color: isNew
              ? AppColors.primary.withValues(alpha: 0.25)
              : AppColors.border,
          width: AppDimens.borderWidth,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimens.radius),
        onTap: () {
          if (isNew) {
            _markAsRead(notification.id);
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconTile(
                icon: style.icon,
                tone: style.color,
                size: 40,
                iconSize: 18,
                isCircle: true,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: AppTextStyles.h3.copyWith(
                              fontSize: 14,
                              fontWeight:
                                  isNew ? FontWeight.w700 : FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          timeago.format(notification.createdAt),
                          style: AppTextStyles.caption.copyWith(
                            fontSize: 11,
                            color: isNew
                                ? AppColors.primary
                                : AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notification.body,
                      style: AppTextStyles.bodySmall.copyWith(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (isNew) ...[
                const SizedBox(width: 8),
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(top: 5),
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
