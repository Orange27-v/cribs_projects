import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimens.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/navigation/app_navigator.dart';
import '../../features/chat/models/chat_models.dart';
import '../../features/chat/widgets/chat_list_tile.dart';
import '../../provider/user_provider.dart';
import '../../services/chat_service.dart';
import '../../services/socket_service.dart';
import '../../utils/error_handler.dart';
import '../../utils/snackbar_helper.dart';
import '../../widgets/app_header_bar.dart';
import '../../widgets/state_views.dart';
import '../search/search_screen.dart';
import 'conversation.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen>
    with WidgetsBindingObserver {
  final ChatService _chatService = ChatService();
  final TextEditingController _searchController = TextEditingController();

  String? _currentUserId;
  Stream<List<Map<String, dynamic>>>? _conversationsStream;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncUserAndConnect();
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

  void _syncUserAndConnect() {
    final userProvider = Provider.of<UserProvider>(context);
    final rawUserId = userProvider.user?['user_id']?.toString();
    if (rawUserId == null || rawUserId.isEmpty) return;

    final userId = 'user_$rawUserId';
    if (!SocketService.isConnected()) {
      SocketService.connect(userId);
    }

    if (_currentUserId != userId || _conversationsStream == null) {
      _currentUserId = userId;
      _conversationsStream = _chatService.getConversationsStream(userId);
    }
  }

  void _openConversation(ChatSummary chat) {
    if (chat.unreadCount > 0 && _currentUserId != null) {
      _chatService.markAsRead(chat.id, _currentUserId!);
    }

    AppNavigator.push(
      context,
      ConversationScreen(
        conversationId: chat.id,
        otherParticipantId: chat.otherParticipantId,
        agentName: chat.name,
        agentImageUrl: chat.imageUrl,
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
      if (mounted) {
        SnackbarHelper.showSuccess(context, 'Conversation deleted');
      }
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(context, ErrorHandler.getErrorMessage(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            const AppHeaderBar(
              title: 'Messages',
              showBack: false,
              showScheduleAndNotifications: true,
            ),
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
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
      return const LoadingIndicatorView();
    }

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _conversationsStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const LoadingIndicatorView();
        }

        if (snapshot.hasError) {
          return ErrorStateView(
            title: 'Unable to Load Messages',
            message: ErrorHandler.getErrorMessage(snapshot.error),
            icon: FeatherIcons.messageCircle,
            onRetry: () => _chatService.refreshConversations(_currentUserId!),
          );
        }

        final allChats = (snapshot.data ?? [])
            .map((json) {
              try {
                return ChatSummary.fromJson(json);
              } catch (_) {
                return null;
              }
            })
            .whereType<ChatSummary>()
            .toList();

        final chats = _searchQuery.isEmpty
            ? allChats
            : allChats.where((c) {
                final q = _searchQuery.toLowerCase();
                return c.name.toLowerCase().contains(q) ||
                    c.message.toLowerCase().contains(q) ||
                    c.tags.any((t) => t.toLowerCase().contains(q));
              }).toList();

        if (chats.isEmpty) {
          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () =>
                _chatService.refreshConversations(_currentUserId!),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 90),
                EmptyStateView(
                  icon: FeatherIcons.messageCircle,
                  title: _searchQuery.isNotEmpty
                      ? 'No matching chats'
                      : 'No conversations yet',
                  subtitle: _searchQuery.isNotEmpty
                      ? 'Try searching for another agent or topic'
                      : 'Start chatting with agents about properties you like',
                  actionLabel: _searchQuery.isEmpty ? 'Explore Properties' : null,
                  onAction: _searchQuery.isEmpty
                      ? () => AppNavigator.push(context, const SearchScreen())
                      : null,
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => _chatService.refreshConversations(_currentUserId!),
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: chats.length,
            separatorBuilder: (_, __) => const Divider(
              height: 0.5,
              thickness: 0.5,
              indent: 82,
            ),
            itemBuilder: (context, index) {
              final chat = chats[index];
              return Dismissible(
                key: ValueKey(chat.id),
                direction: DismissDirection.endToStart,
                confirmDismiss: (_) => _confirmDelete(chat.name),
                onDismissed: (_) => _deleteConversation(chat.id),
                background: Container(
                  color: AppColors.danger,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 24),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(FeatherIcons.trash2,
                          color: AppColors.textInverse, size: 20),
                      SizedBox(width: 6),
                      Text(
                        'Delete',
                        style: TextStyle(
                          color: AppColors.textInverse,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                child: ChatListTile(
                  chat: chat,
                  onTap: () => _openConversation(chat),
                  onTagsUpdated: () {
                    if (_currentUserId != null) {
                      _chatService.refreshConversations(_currentUserId!);
                    }
                  },
                ),
              );
            },
          ),
        );
      },
    );
  }

  Future<bool?> _confirmDelete(String name) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Chat'),
        content: Text('Delete your conversation with $name?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
