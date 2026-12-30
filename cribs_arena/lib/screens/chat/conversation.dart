import 'dart:async';
import 'dart:convert';

import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimens.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/navigation/app_navigator.dart';
import '../../core/utils/formatters.dart';
import '../../features/chat/models/chat_models.dart';
import '../../features/chat/widgets/chat_input_bar.dart';
import '../../features/chat/widgets/location_message_card.dart';
import '../../features/chat/widgets/message_bubble.dart';
import '../../features/chat/widgets/property_message_card.dart';
import '../../provider/user_provider.dart';
import '../../services/chat_service.dart';
import '../../services/socket_service.dart';
import '../../utils/snackbar_helper.dart';
import '../../widgets/state_views.dart';
import '../property/property_details_screen.dart';
import '../review/report_screen.dart';
import '../schedule/schedule_screen.dart';

class ConversationScreen extends StatefulWidget {
  final String conversationId;
  final String otherParticipantId;
  final String agentName;
  final String agentImageUrl;
  final String? initialMessage;
  final Map<String, dynamic>? initialPropertyData;

  const ConversationScreen({
    super.key,
    required this.conversationId,
    required this.otherParticipantId,
    required this.agentName,
    required this.agentImageUrl,
    this.initialMessage,
    this.initialPropertyData,
  });

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  final ScrollController _scrollController = ScrollController();
  final ChatService _chatService = ChatService();

  String? _currentUserId;
  Stream<List<Map<String, dynamic>>>? _messagesStream;
  StreamSubscription<bool>? _connectionSub;
  StreamSubscription<Map<String, dynamic>>? _onlineSub;

  bool _isSocketConnected = true;
  bool _isAgentOnline = false;
  bool _isLoadingOlder = false;

  bool _isSelectionMode = false;
  final Set<String> _selectedMessageIds = {};

  @override
  void initState() {
    super.initState();
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final rawUserId = userProvider.user?['user_id']?.toString();
    if (rawUserId == null || rawUserId.isEmpty) return;

    _currentUserId = 'user_$rawUserId';
    _isSocketConnected = SocketService.isConnected();
    if (!_isSocketConnected) {
      SocketService.connect(_currentUserId!);
    }

    _connectionSub = SocketService.connectionStateStream.listen((connected) {
      if (mounted) setState(() => _isSocketConnected = connected);
    });

    _onlineSub = SocketService.onlineStatusStream.listen((event) {
      if (event['userId']?.toString() == widget.otherParticipantId && mounted) {
        setState(() => _isAgentOnline = event['isOnline'] == true);
      }
    });

    _scrollController.addListener(_onScroll);
    _messagesStream = _chatService.getMessagesStream(widget.conversationId);
    _chatService.markAsRead(widget.conversationId, _currentUserId!);

    if (widget.initialPropertyData != null) {
      _sendInitialPropertyMessage();
    }
  }

  @override
  void dispose() {
    _connectionSub?.cancel();
    _onlineSub?.cancel();
    _scrollController.dispose();
    _chatService.clearActiveConversation();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    // Because ListView is reversed, maxScrollExtent is the oldest message (top).
    if (pos.pixels >= pos.maxScrollExtent - 160 &&
        !_isLoadingOlder &&
        _chatService.hasMoreMessages) {
      _loadOlder();
    }
  }

  Future<void> _loadOlder() async {
    setState(() => _isLoadingOlder = true);
    await _chatService.loadOlderMessages(widget.conversationId);
    if (mounted) setState(() => _isLoadingOlder = false);
  }

  Future<void> _sendInitialPropertyMessage() async {
    if (_currentUserId == null || widget.initialPropertyData == null) return;
    if (!SocketService.isConnected()) {
      try {
        await SocketService.connectionStateStream
            .firstWhere((c) => c)
            .timeout(const Duration(seconds: 4));
      } catch (_) {}
    }
    if (!mounted) return;
    SocketService.sendMessage({
      'conversationId': widget.conversationId,
      'fromId': _currentUserId,
      'toId': widget.otherParticipantId,
      'text': 'Shared a property',
      'messageType': 'property',
      'propertyData': jsonEncode(widget.initialPropertyData),
    });
  }

  void _sendMessage(String text) {
    if (text.trim().isEmpty || _currentUserId == null) return;
    final cleanText = text.trim();
    final tempId = 'temp_${DateTime.now().microsecondsSinceEpoch}';

    _chatService.addOptimisticMessage(
      clientTempId: tempId,
      conversationId: widget.conversationId,
      senderId: _currentUserId!,
      text: cleanText,
    );

    final sent = SocketService.sendMessage({
      'conversationId': widget.conversationId,
      'fromId': _currentUserId,
      'toId': widget.otherParticipantId,
      'text': cleanText,
    });

    if (!sent) {
      SocketService.connect(_currentUserId!);
      SnackbarHelper.showError(
        context,
        'Reconnecting to chat server. Please try again in a moment.',
      );
    }

    _scrollToBottom();
  }

  void _sendLocationMessage(LatLng location) {
    if (_currentUserId == null) return;
    final locationText = 'Location: ${location.latitude}, ${location.longitude}';
    final tempId = 'temp_${DateTime.now().microsecondsSinceEpoch}';

    _chatService.addOptimisticMessage(
      clientTempId: tempId,
      conversationId: widget.conversationId,
      senderId: _currentUserId!,
      text: locationText,
      messageType: 'location',
    );

    SocketService.sendMessage({
      'conversationId': widget.conversationId,
      'fromId': _currentUserId,
      'toId': widget.otherParticipantId,
      'text': locationText,
    });

    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0.0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _toggleSelectionMode([String? initialMessageId]) {
    setState(() {
      _isSelectionMode = !_isSelectionMode;
      _selectedMessageIds.clear();
      if (_isSelectionMode && initialMessageId != null) {
        _selectedMessageIds.add(initialMessageId);
      }
    });
  }

  void _toggleMessageSelection(String messageId) {
    setState(() {
      if (_selectedMessageIds.contains(messageId)) {
        _selectedMessageIds.remove(messageId);
      } else {
        _selectedMessageIds.add(messageId);
      }
    });
  }

  Future<void> _deleteSelectedMessages() async {
    if (_selectedMessageIds.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Messages'),
        content: Text('Delete ${_selectedMessageIds.length} message(s)?'),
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

    if (confirmed == true && mounted) {
      final ids = _selectedMessageIds.toList();
      _toggleSelectionMode();
      try {
        await _chatService.deleteMessages(widget.conversationId, ids);
      } catch (e) {
        if (mounted) {
          SnackbarHelper.showError(context, 'Failed to delete messages: $e');
        }
      }
    }
  }

  String _formatDateLabel(DateTime? dt) {
    if (dt == null) return '';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return DateFormat('MMM d, y').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          if (!_isSocketConnected)
            Container(
              width: double.infinity,
              color: AppColors.warningLight,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(FeatherIcons.refreshCw,
                      size: 14, color: AppColors.warning),
                  const SizedBox(width: 6),
                  Text(
                    'Reconnecting to live chat...',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.warning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          Expanded(child: _buildMessagesList()),
          ChatInputBar(
            onSendMessage: _sendMessage,
            onSendLocation: _sendLocationMessage,
            recipientName: widget.agentName,
            initialMessage: widget.initialMessage,
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    if (_isSelectionMode) {
      return AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(FeatherIcons.x),
          onPressed: () => _toggleSelectionMode(),
        ),
        title: Text('${_selectedMessageIds.length} selected'),
        actions: [
          if (_selectedMessageIds.isNotEmpty)
            IconButton(
              icon: const Icon(FeatherIcons.trash2,
                  color: AppColors.danger),
              onPressed: _deleteSelectedMessages,
              tooltip: 'Delete selected',
            ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(0.5),
          child: Divider(height: 0.5, thickness: 0.5),
        ),
      );
    }

    final avatarUrl = AppFormatters.resolveStorageUrl(widget.agentImageUrl);
    return AppBar(
      backgroundColor: AppColors.surface,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        icon: const Icon(FeatherIcons.arrowLeft),
        onPressed: () => AppNavigator.safePop(context),
      ),
      titleSpacing: 4,
      title: Row(
        children: [
          Stack(
            children: [
              CircleAvatar(
                radius: 19,
                backgroundColor: AppColors.primaryLight,
                backgroundImage: avatarUrl.startsWith('http')
                    ? NetworkImage(avatarUrl)
                    : const AssetImage('assets/images/default_profile.jpg')
                        as ImageProvider,
              ),
              if (_isAgentOnline)
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      color: AppColors.success,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.surface, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.agentName,
                  style: AppTextStyles.h3.copyWith(fontSize: 16),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  _isAgentOnline ? 'Online' : 'Agent chat',
                  style: AppTextStyles.caption.copyWith(
                    color: _isAgentOnline
                        ? AppColors.success
                        : AppColors.textMuted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(FeatherIcons.calendar, size: 20),
          tooltip: 'My Schedule',
          onPressed: () => AppNavigator.push(context, const MyScheduleScreen()),
        ),
        IconButton(
          icon: const Icon(FeatherIcons.flag, size: 20),
          tooltip: 'Report Agent',
          onPressed: () {
            final numericId = widget.otherParticipantId
                .replaceAll('agent_', '')
                .replaceAll('user_', '');
            AppNavigator.push(context, ReportScreen(agentId: numericId));
          },
        ),
      ],
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(0.5),
        child: Divider(height: 0.5, thickness: 0.5),
      ),
    );
  }

  Widget _buildMessagesList() {
    if (_currentUserId == null || _messagesStream == null) {
      return const LoadingIndicatorView();
    }

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _messagesStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const LoadingIndicatorView();
        }

        if (snapshot.hasError) {
          return ErrorStateView(
            title: 'Unable to Load Messages',
            message: 'Pull or tap retry to reconnect.',
            icon: FeatherIcons.messageCircle,
            onRetry: () => _chatService.refreshMessages(widget.conversationId),
          );
        }

        final chronological = (snapshot.data ?? [])
            .map((json) {
              try {
                return ChatMessage.fromJson(json, _currentUserId!);
              } catch (_) {
                return null;
              }
            })
            .whereType<ChatMessage>()
            .toList();

        if (chronological.isEmpty) {
          return const EmptyStateView(
            icon: FeatherIcons.messageSquare,
            title: 'Say hello',
            subtitle: 'Send a message or share your location to get started',
          );
        }

        final reversed = chronological.reversed.toList();
        return ListView.builder(
          controller: _scrollController,
          reverse: true,
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimens.screenPaddingH,
            vertical: 12,
          ),
          itemCount: reversed.length + (_isLoadingOlder ? 1 : 0),
          itemBuilder: (context, index) {
            if (_isLoadingOlder && index == reversed.length) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: LoadingIndicatorView(),
              );
            }

            final message = reversed[index];
            final olderMessage =
                index + 1 < reversed.length ? reversed[index + 1] : null;
            final currentDay = _formatDateLabel(message.timestamp);
            final olderDay = _formatDateLabel(olderMessage?.timestamp);
            final showDateHeader =
                currentDay.isNotEmpty && currentDay != olderDay;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showDateHeader) DateSeparator(label: currentDay),
                _buildMessageRow(message),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildMessageRow(ChatMessage message) {
    final isUser = message.sender == MessageSender.user;
    final isSelected = _selectedMessageIds.contains(message.id);

    return GestureDetector(
      onLongPress: () {
        if (!_isSelectionMode) {
          _toggleSelectionMode(message.id);
        }
      },
      onTap: _isSelectionMode ? () => _toggleMessageSelection(message.id) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment:
              isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
          children: [
            if (_isSelectionMode)
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Icon(
                  isSelected
                      ? FeatherIcons.checkCircle
                      : FeatherIcons.circle,
                  size: 20,
                  color: isSelected ? AppColors.primary : AppColors.textMuted,
                ),
              ),
            Flexible(
              child: _buildBubbleContent(message, isUser),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBubbleContent(ChatMessage message, bool isUser) {
    if (message.messageType == MessageType.property &&
        message.propertyData != null) {
      final propData = message.propertyData!;
      return PropertyMessageCard(
        message: message,
        isUser: isUser,
        onBookInspection: () =>
            AppNavigator.push(context, const MyScheduleScreen()),
        onViewProperty: () {
          if (propData.propertyId.isEmpty) {
            SnackbarHelper.showError(context, 'Invalid property ID');
            return;
          }
          AppNavigator.push(
            context,
            PropertyDetailsScreen(propertyId: propData.propertyId),
          );
        },
      );
    }

    if (message.messageType == MessageType.location) {
      return LocationMessageCard(message: message, isUser: isUser);
    }

    return TextMessageBubble(message: message, isUser: isUser);
  }
}
