import 'dart:async';

import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/core/utils/formatters.dart';
import 'package:cribs_agents/provider/agent_provider.dart';
import 'package:cribs_agents/screens/chat/conversation.dart';
import 'package:cribs_agents/services/chat_service.dart';
import 'package:cribs_agents/services/socket_service.dart';
import 'package:cribs_agents/utils/error_handler.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/shimmer_box.dart';
import 'package:cribs_agents/widgets/state_views.dart';
import 'package:cribs_agents/widgets/status_badge.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// ============================================================================
// DATA MODELS
// ============================================================================

class Chat {
  final String id;
  final String otherParticipantId;
  final String imageUrl;
  final String name;
  final String message;
  final String time;
  final int unreadCount;
  final bool isOnline;
  final List<String> tags;

  const Chat({
    required this.id,
    required this.otherParticipantId,
    required this.imageUrl,
    required this.name,
    required this.message,
    required this.time,
    this.unreadCount = 0,
    this.isOnline = false,
    this.tags = const [],
  });

  factory Chat.fromJson(Map<String, dynamic> json) {
    final otherParticipant =
        (json['other_participant'] as Map?)?.cast<String, dynamic>() ??
            const <String, dynamic>{};
    final lastMessage = (json['last_message'] as Map?)?.cast<String, dynamic>();

    return Chat(
      id: json['id']?.toString() ?? '',
      otherParticipantId: otherParticipant['id']?.toString() ?? 'unknown',
      imageUrl: otherParticipant['profile_picture_url']?.toString() ?? '',
      name: otherParticipant['name']?.toString() ?? 'Unknown',
      message: lastMessage?['message']?.toString().isNotEmpty == true
          ? lastMessage!['message'].toString()
          : 'No messages yet',
      time: AppFormatters.formatChatListTime(
        lastMessage?['created_at']?.toString(),
      ),
      unreadCount: (json['unread_count'] as num?)?.toInt() ?? 0,
      isOnline: otherParticipant['is_online'] == true,
      tags: List<String>.from(json['tags'] as List? ?? const []),
    );
  }

  Chat copyWith({
    String? id,
    String? otherParticipantId,
    String? imageUrl,
    String? name,
    String? message,
    String? time,
    int? unreadCount,
    bool? isOnline,
    List<String>? tags,
  }) {
    return Chat(
      id: id ?? this.id,
      otherParticipantId: otherParticipantId ?? this.otherParticipantId,
      imageUrl: imageUrl ?? this.imageUrl,
      name: name ?? this.name,
      message: message ?? this.message,
      time: time ?? this.time,
      unreadCount: unreadCount ?? this.unreadCount,
      isOnline: isOnline ?? this.isOnline,
      tags: tags ?? this.tags,
    );
  }
}

// ============================================================================
// MAIN SCREEN
// ============================================================================

class ChatListScreen extends StatefulWidget {
  final ChatService? chatService;
  final bool enableSocket;

  const ChatListScreen({
    super.key,
    this.chatService,
    this.enableSocket = true,
  });

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen>
    with WidgetsBindingObserver {
  late final ChatService _chatService;
  final TextEditingController _searchController = TextEditingController();

  String? _currentUserId;
  Stream<List<Map<String, dynamic>>>? _conversationsStream;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _chatService = widget.chatService ?? ChatService();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeChatList();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAgentFromProvider();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _currentUserId != null) {
      _chatService.refreshConversations(_currentUserId!);
    }
  }

  void _syncAgentFromProvider() {
    final agentProvider = Provider.of<AgentProvider>(context);
    final agentId = agentProvider.agent?.agentId.toString();
    if (agentId == null || agentId.isEmpty) return;

    final userId = 'agent_$agentId';
    if (widget.enableSocket && !SocketService.isConnected()) {
      SocketService.connect(userId);
    }

    if (_currentUserId != userId || _conversationsStream == null) {
      _currentUserId = userId;
      _conversationsStream = _chatService.getConversationsStream(userId);
    }
  }

  Future<void> _initializeChatList() async {
    final agentProvider = Provider.of<AgentProvider>(context, listen: false);
    final rawAgentId = agentProvider.agent?.agentId.toString();

    if (rawAgentId == null || rawAgentId.isEmpty) {
      await agentProvider.fetchAgentProfile();
      if (!mounted) return;
    }

    final resolvedAgentId = agentProvider.agent?.agentId.toString();
    if (resolvedAgentId == null || resolvedAgentId.isEmpty) return;

    final userId = 'agent_$resolvedAgentId';
    if (widget.enableSocket && !SocketService.isConnected()) {
      SocketService.connect(userId);
    }

    if (mounted && (_currentUserId != userId || _conversationsStream == null)) {
      setState(() {
        _currentUserId = userId;
        _conversationsStream = _chatService.getConversationsStream(userId);
      });
    }
  }

  void _navigateToConversation(Chat chat) {
    if (chat.unreadCount > 0 && _currentUserId != null) {
      _chatService.markAsRead(chat.id, _currentUserId!);
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ConversationScreen(
          conversationId: chat.id,
          otherParticipantId: chat.otherParticipantId,
          participantName: chat.name,
          participantImageUrl: chat.imageUrl,
        ),
      ),
    ).then((_) {
      if (_currentUserId != null) {
        _chatService.refreshConversations(_currentUserId!);
      }
    });
  }

  Future<void> _deleteConversation(String conversationId) async {
    try {
      await _chatService.deleteConversation(conversationId);
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Conversation deleted'),
          backgroundColor: AppColors.primary,
          duration: Duration(seconds: 2),
        ),
      );
      if (_currentUserId != null) {
        _chatService.refreshConversations(_currentUserId!);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ErrorHandler.getErrorMessage(e)),
          backgroundColor: AppColors.danger,
          duration: const Duration(seconds: 3),
          action: SnackBarAction(
            label: 'Retry',
            textColor: AppColors.textInverse,
            onPressed: () => _deleteConversation(conversationId),
          ),
        ),
      );
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hPad = AppDimens.horizontalPadding(context);
    final searchEdgePad = (hPad - 4).clamp(10.0, 28.0);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            const AppHeaderBar(
              title: 'Messages',
              showBack: false,
              showBottomBorder: false,
              showScheduleAndNotifications: true,
            ),
            Container(
              color: AppColors.surface,
              padding: EdgeInsets.fromLTRB(
                searchEdgePad,
                8,
                searchEdgePad,
                12,
              ),
              child: Container(
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(AppDimens.radius),
                  border: Border.all(
                    color: AppColors.border,
                    width: AppDimens.borderWidth,
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      FeatherIcons.search,
                      size: 17,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: (v) =>
                            setState(() => _searchQuery = v.trim()),
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Search conversations...',
                          hintStyle: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.textMuted,
                          ),
                          isDense: true,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                    if (_searchQuery.isNotEmpty)
                      InkWell(
                        onTap: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                        child: const Icon(
                          FeatherIcons.x,
                          size: 17,
                          color: AppColors.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const Divider(height: 0.5, thickness: 0.5),
            Expanded(child: _buildChatList()),
          ],
        ),
      ),
    );
  }

  Widget _buildChatList() {
    if (_currentUserId == null || _conversationsStream == null) {
      return ListView.separated(
        padding: EdgeInsets.all(AppDimens.horizontalPadding(context)),
        itemCount: 6,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, __) => const SkeletonListRow(),
      );
    }

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _conversationsStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return ListView.separated(
            padding: EdgeInsets.all(AppDimens.horizontalPadding(context)),
            itemCount: 6,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, __) => const SkeletonListRow(),
          );
        }

        if (snapshot.hasError) {
          return ErrorStateView(
            title: 'Unable to Load Messages',
            message: getErrorMessage(snapshot.error),
            onRetry: () => _chatService.refreshConversations(_currentUserId!),
          );
        }

        final allChats = _parseChats(snapshot.data ?? []);
        final chats = _searchQuery.isEmpty
            ? allChats
            : allChats.where((c) {
                final q = _searchQuery.toLowerCase();
                return c.name.toLowerCase().contains(q) ||
                    c.message.toLowerCase().contains(q) ||
                    c.tags.any((t) => t.toLowerCase().contains(q));
              }).toList();

        if (chats.isEmpty) {
          return _buildEmptyState();
        }

        return _buildChatListView(chats);
      },
    );
  }

  List<Chat> _parseChats(List<Map<String, dynamic>> rawConversations) {
    return rawConversations
        .map((json) {
          try {
            return Chat.fromJson(json);
          } catch (_) {
            return null;
          }
        })
        .whereType<Chat>()
        .toList();
  }

  Widget _buildEmptyState() {
    return CustomRefreshIndicator(
      onRefresh: () => _chatService.refreshConversations(_currentUserId!),
      color: AppColors.primary,
      backgroundColor: AppColors.surface,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: EmptyStateView(
                icon: FeatherIcons.messageCircle,
                title: _searchQuery.isNotEmpty
                    ? 'No matching chats'
                    : 'No Conversations Yet',
                subtitle: _searchQuery.isNotEmpty
                    ? 'Try searching for another client or topic.'
                    : 'Start chatting with clients interested in your properties.',
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildChatListView(List<Chat> chats) {
    return CustomRefreshIndicator(
      onRefresh: () => _chatService.refreshConversations(_currentUserId!),
      color: AppColors.primary,
      backgroundColor: AppColors.surface,
      child: ListView.separated(
        padding: EdgeInsets.zero,
        itemCount: chats.length,
        separatorBuilder: (_, __) => const Divider(
          height: 0.5,
          thickness: 0.5,
          indent: 82,
        ),
        itemBuilder: (context, index) {
          final chat = chats[index];
          return _DismissibleChatItem(
            chat: chat,
            onDelete: () => _deleteConversation(chat.id),
            onTap: () => _navigateToConversation(chat),
            onTagsUpdated: () {
              if (_currentUserId != null) {
                _chatService.refreshConversations(_currentUserId!);
              }
            },
          );
        },
      ),
    );
  }
}

// ============================================================================
// DISMISSIBLE CHAT ITEM WRAPPER
// ============================================================================

class _DismissibleChatItem extends StatelessWidget {
  final Chat chat;
  final VoidCallback onDelete;
  final VoidCallback onTap;
  final VoidCallback onTagsUpdated;

  const _DismissibleChatItem({
    required this.chat,
    required this.onDelete,
    required this.onTap,
    required this.onTagsUpdated,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey(chat.id),
      direction: DismissDirection.endToStart,
      secondaryBackground: _buildDeleteBackground(),
      background: Container(color: Colors.transparent),
      confirmDismiss: (_) => _showDeleteConfirmation(context),
      onDismissed: (_) => _handleDismiss(context),
      child: ChatListItem(
        chat: chat,
        onTagsUpdated: (_) => onTagsUpdated(),
        onTap: onTap,
      ),
    );
  }

  Widget _buildDeleteBackground() {
    return Container(
      color: AppColors.danger,
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 24),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            FeatherIcons.trash2,
            color: AppColors.textInverse,
            size: 19,
          ),
          const SizedBox(width: 6),
          Text(
            'Delete',
            style: AppTextStyles.button.copyWith(
              color: AppColors.textInverse,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Future<bool?> _showDeleteConfirmation(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (dialogCtx) => CustomAlertDialog(
        title: const Text('Delete Conversation'),
        content: Text('Delete chat with ${chat.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleDismiss(BuildContext context) async {
    try {
      onDelete();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ErrorHandler.getErrorMessage(e)),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }
}

// ============================================================================
// CHAT LIST ITEM
// ============================================================================

class ChatListItem extends StatelessWidget {
  final Chat chat;
  final Function(List<String>) onTagsUpdated;
  final VoidCallback onTap;

  const ChatListItem({
    super.key,
    required this.chat,
    required this.onTagsUpdated,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasUnread = chat.unreadCount > 0;
    final hPad = AppDimens.horizontalPadding(context);

    return Material(
      color: hasUnread
          ? AppColors.primaryLight.withValues(alpha: 0.45)
          : AppColors.surface,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 12),
          child: Row(
            children: [
              _ChatAvatar(chat: chat),
              const SizedBox(width: 14),
              Expanded(child: _ChatContent(chat: chat)),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// CHAT AVATAR
// ============================================================================

class _ChatAvatar extends StatelessWidget {
  final Chat chat;

  const _ChatAvatar({required this.chat});

  @override
  Widget build(BuildContext context) {
    final hasUnread = chat.unreadCount > 0;

    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: hasUnread ? AppColors.primary : AppColors.border,
              width: hasUnread ? 1.5 : AppDimens.borderWidth,
            ),
          ),
          child: CircleAvatar(
            radius: 26,
            backgroundImage: getResolvedImageProvider(chat.imageUrl),
            backgroundColor: AppColors.primaryLight,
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
                border: Border.all(color: AppColors.surface, width: 2),
              ),
            ),
          ),
      ],
    );
  }
}

// ============================================================================
// CHAT CONTENT
// ============================================================================

class _ChatContent extends StatelessWidget {
  final Chat chat;

  const _ChatContent({required this.chat});

  @override
  Widget build(BuildContext context) {
    final hasUnread = chat.unreadCount > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                chat.name,
                style: AppTextStyles.h3.copyWith(
                  fontSize: 15,
                  fontWeight: hasUnread ? FontWeight.w700 : FontWeight.w600,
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
                color: hasUnread ? AppColors.primary : AppColors.textMuted,
                fontWeight: hasUnread ? FontWeight.w700 : FontWeight.w500,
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
                  fontWeight: hasUnread ? FontWeight.w500 : FontWeight.w400,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (hasUnread) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                ),
                child: Text(
                  chat.unreadCount > 99 ? '99+' : '${chat.unreadCount}',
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
    );
  }
}
