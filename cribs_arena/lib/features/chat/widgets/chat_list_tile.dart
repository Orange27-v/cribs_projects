import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimens.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../screens/chat/components/add_tag_bottom_sheet.dart';
import '../../../widgets/status_badge.dart';
import '../models/chat_models.dart';

/// Clean flat conversation list item with online dot, unread pill, and tags.
class ChatListTile extends StatelessWidget {
  final ChatSummary chat;
  final VoidCallback onTap;
  final VoidCallback onTagsUpdated;

  const ChatListTile({
    super.key,
    required this.chat,
    required this.onTap,
    required this.onTagsUpdated,
  });

  @override
  Widget build(BuildContext context) {
    final hasUnread = chat.unreadCount > 0;
    final avatarUrl = AppFormatters.resolveStorageUrl(chat.imageUrl);

    return Material(
      color: hasUnread
          ? AppColors.primaryLight.withValues(alpha: 0.45)
          : AppColors.surface,
      child: InkWell(
        onTap: onTap,
        onLongPress: () => _openTagSheet(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Stack(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: hasUnread ? AppColors.primary : AppColors.border,
                        width: hasUnread ? 1.5 : 0.5,
                      ),
                    ),
                    child: CircleAvatar(
                      radius: 26,
                      backgroundColor: AppColors.primaryLight,
                      backgroundImage: avatarUrl.startsWith('http')
                          ? NetworkImage(avatarUrl)
                          : const AssetImage('assets/images/default_profile.jpg')
                              as ImageProvider,
                    ),
                  ),
                  if (chat.isOnline)
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        width: 13,
                        height: 13,
                        decoration: BoxDecoration(
                          color: AppColors.success,
                          shape: BoxShape.circle,
                          border:
                              Border.all(color: AppColors.surface, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            chat.name,
                            style: AppTextStyles.h3.copyWith(
                              fontSize: 15,
                              fontWeight:
                                  hasUnread ? FontWeight.w700 : FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          chat.time,
                          style: AppTextStyles.caption.copyWith(
                            fontSize: 11,
                            color: hasUnread
                                ? AppColors.primary
                                : AppColors.textMuted,
                            fontWeight:
                                hasUnread ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            chat.message,
                            style: AppTextStyles.bodyMedium.copyWith(
                              fontSize: 13,
                              color: hasUnread
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary,
                              fontWeight:
                                  hasUnread ? FontWeight.w500 : FontWeight.w400,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (hasUnread) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius:
                                  BorderRadius.circular(AppDimens.radiusPill),
                            ),
                            child: Text(
                              chat.unreadCount > 99
                                  ? '99+'
                                  : '${chat.unreadCount}',
                              style: const TextStyle(
                                color: AppColors.textInverse,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (chat.tags.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: chat.tags.take(2).map((tag) {
                          return StatusBadge(
                            text: tag,
                            color: AppColors.primaryDark,
                            backgroundColor: AppColors.primaryLight,
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openTagSheet(BuildContext context) async {
    final updated = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddTagBottomSheet(
        chatIdentifier: chat.otherParticipantId,
        currentTags: chat.tags,
      ),
    );
    if (updated != null) {
      onTagsUpdated();
    }
  }
}
