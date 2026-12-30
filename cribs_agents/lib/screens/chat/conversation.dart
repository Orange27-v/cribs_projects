import 'dart:async';
import 'dart:convert';

import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/core/navigation/app_navigator.dart';
import 'package:cribs_agents/features/chat/widgets/agent_chat_input_bar.dart';
import 'package:cribs_agents/features/chat/widgets/agent_message_bubble.dart';
import 'package:cribs_agents/features/chat/widgets/agent_property_message_card.dart';
import 'package:cribs_agents/features/chat/widgets/location_message_tile.dart';
import 'package:cribs_agents/models/property.dart';
import 'package:cribs_agents/provider/agent_provider.dart';
import 'package:cribs_agents/screens/properties/properties_screen.dart';
import 'package:cribs_agents/screens/properties/view_property_screen.dart';
import 'package:cribs_agents/screens/review/report_screen.dart';
import 'package:cribs_agents/screens/schedule/schedule_screen.dart';
import 'package:cribs_agents/services/chat_service.dart';
import 'package:cribs_agents/services/property_service.dart';
import 'package:cribs_agents/services/socket_service.dart';
import 'package:cribs_agents/widgets/state_views.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

//----------- DATA MODELS -----------

enum MessageSender { me, other }

enum MessageType { text, location, property }

class Message {
  final String id;
  final String text;
  final MessageSender sender;
  final DateTime? timestamp;
  final String time;
  final String? imageUrl;
  final String? cardTitle;
  final IconData? cardIcon;
  final MessageType messageType;
  final PropertyMessageData? propertyData;

  Message({
    required this.id,
    required this.text,
    required this.sender,
    required this.time,
    this.timestamp,
    this.imageUrl,
    this.cardTitle,
    this.cardIcon,
    this.messageType = MessageType.text,
    this.propertyData,
  });

  factory Message.fromJson(Map<String, dynamic> json, String currentUserId) {
    final senderId = (json['senderId'] ??
                json['fromId'] ??
                json['sender_id'] ??
                json['from_id'])
            ?.toString() ??
        '';
    final isCurrentUser = senderId.isNotEmpty && senderId == currentUserId;

    final bool isCardMessage = json['type'] == 'card';
    final String? imageUrl =
        isCardMessage ? json['image_url']?.toString() : null;
    final String? cardTitle =
        isCardMessage ? json['card_title']?.toString() : null;
    final IconData? cardIcon = isCardMessage ? Icons.info_outline : null;

    var msgType = MessageType.text;
    PropertyMessageData? propData;

    final rawMessageType = json['messageType']?.toString();
    if (rawMessageType == 'property' && json['propertyData'] != null) {
      msgType = MessageType.property;
      dynamic rawProp = json['propertyData'];
      if (rawProp is String) {
        try {
          rawProp = jsonDecode(rawProp);
        } catch (_) {}
      }
      if (rawProp is Map) {
        propData =
            PropertyMessageData.fromJson(Map<String, dynamic>.from(rawProp));
      }
    } else if (rawMessageType == 'location' ||
        _isLocationText(json['text']?.toString() ?? '')) {
      msgType = MessageType.location;
    }

    final rawTs = json['timestamp']?.toString();
    final parsedTs = rawTs != null ? DateTime.tryParse(rawTs)?.toLocal() : null;

    return Message(
      id: (json['_id'] ?? json['id'] ?? DateTime.now().microsecondsSinceEpoch)
          .toString(),
      text: json['text']?.toString() ?? '',
      sender: isCurrentUser ? MessageSender.me : MessageSender.other,
      timestamp: parsedTs,
      time: parsedTs != null ? DateFormat.jm().format(parsedTs) : '',
      imageUrl: imageUrl,
      cardTitle: cardTitle,
      cardIcon: cardIcon,
      messageType: msgType,
      propertyData: propData,
    );
  }

  static bool _isLocationText(String text) {
    return RegExp(r'Location:\s*-?\d+\.\d+,\s*-?\d+\.\d+').hasMatch(text);
  }
}

class PropertyMessageData {
  final String propertyId;
  final String title;
  final String type;
  final String location;
  final double price;
  final int beds;
  final int baths;
  final List<String> images;
  final String listingType;

  PropertyMessageData({
    required this.propertyId,
    required this.title,
    required this.type,
    required this.location,
    required this.price,
    required this.beds,
    required this.baths,
    required this.images,
    required this.listingType,
  });

  factory PropertyMessageData.fromJson(Map<String, dynamic> json) {
    var imagesList = <String>[];
    if (json['images'] is List) {
      imagesList = (json['images'] as List)
          .map((e) => e.toString())
          .where((e) => e.isNotEmpty)
          .toList();
    } else if (json['image'] != null) {
      imagesList = [json['image'].toString()];
    }

    return PropertyMessageData(
      propertyId: (json['propertyId'] ?? json['id'])?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      location: json['location']?.toString() ?? '',
      price: (json['price'] is num) ? (json['price'] as num).toDouble() : 0.0,
      beds: (json['beds'] is num) ? (json['beds'] as num).toInt() : 0,
      baths: (json['baths'] is num) ? (json['baths'] as num).toInt() : 0,
      images: imagesList,
      listingType: json['listingType']?.toString() ?? '',
    );
  }
}

//----------- CONVERSATION SCREEN -----------

class ConversationScreen extends StatefulWidget {
  final String conversationId;
  final String otherParticipantId;
  final String participantName;
  final String participantImageUrl;
  final String? initialMessage;
  final ChatService? chatService;
  final PropertyService? propertyService;
  final bool enableSocket;

  const ConversationScreen({
    super.key,
    required this.conversationId,
    required this.otherParticipantId,
    required this.participantName,
    required this.participantImageUrl,
    this.initialMessage,
    this.chatService,
    this.propertyService,
    this.enableSocket = true,
  });

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  final ScrollController _scrollController = ScrollController();
  late final ChatService _chatService;
  late final PropertyService _propertyService;

  String? _currentUserId;
  Stream<List<Map<String, dynamic>>>? _messagesStream;
  StreamSubscription<Map<String, dynamic>>? _onlineSub;

  bool _isParticipantOnline = false;
  bool _isSelectionMode = false;
  final Set<String> _selectedMessageIds = {};

  @override
  void initState() {
    super.initState();
    _chatService = widget.chatService ?? ChatService();
    _propertyService = widget.propertyService ?? PropertyService();

    final agentProvider = Provider.of<AgentProvider>(context, listen: false);
    final rawAgentId = agentProvider.agent?.agentId.toString();
    if (rawAgentId == null || rawAgentId.isEmpty) return;

    _currentUserId = 'agent_$rawAgentId';

    if (widget.enableSocket && !SocketService.isConnected()) {
      SocketService.connect(_currentUserId!);
    }

    _onlineSub = SocketService.onlineStatusStream.listen((event) {
      if (event['userId']?.toString() == widget.otherParticipantId && mounted) {
        setState(() => _isParticipantOnline = event['isOnline'] == true);
      }
    });

    _messagesStream = _chatService.getMessagesStream(widget.conversationId);
    _chatService.markAsRead(widget.conversationId, _currentUserId!);
    _chatService.refreshMessages(widget.conversationId);
  }

  @override
  void dispose() {
    _onlineSub?.cancel();
    _scrollController.dispose();
    _chatService.clearActiveConversation();
    super.dispose();
  }

  void _sendMessage(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _currentUserId == null) return;

    SocketService.sendMessage({
      'conversationId': widget.conversationId,
      'fromId': _currentUserId,
      'toId': widget.otherParticipantId,
      'text': trimmed,
    });

    if (!SocketService.isConnected()) {
      SocketService.connect(_currentUserId!);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reconnecting to live chat. Please try again shortly.'),
          backgroundColor: AppColors.danger,
        ),
      );
    }

    _scrollToBottom();
  }

  void _sendLocationMessage(LatLng location) {
    if (_currentUserId == null) return;
    SocketService.sendMessage({
      'conversationId': widget.conversationId,
      'fromId': _currentUserId,
      'toId': widget.otherParticipantId,
      'text': 'Location: ${location.latitude}, ${location.longitude}',
      'messageType': 'location',
    });
    _scrollToBottom();
  }

  void _sendPropertyMessage(Property property) {
    if (_currentUserId == null) return;

    final propertyData = {
      'id': property.id,
      'propertyId': property.propertyId,
      'title': property.title,
      'type': property.type,
      'location': property.location,
      'price': property.price,
      'beds': property.beds,
      'baths': property.baths,
      'images': property.images ?? const <String>[],
      'image': (property.images != null && property.images!.isNotEmpty)
          ? property.images![0]
          : null,
      'listingType': property.listingType,
    };

    SocketService.sendMessage({
      'conversationId': widget.conversationId,
      'fromId': _currentUserId,
      'toId': widget.otherParticipantId,
      'text': 'Shared property: ${property.title} - ${property.location}',
      'messageType': 'property',
      'propertyData': jsonEncode(propertyData),
    });

    _scrollToBottom();
  }

  Future<void> _handleViewProperty(PropertyMessageData propertyData) async {
    if (propertyData.propertyId.isEmpty) {
      AppNavigator.push(context, const PropertiesScreen());
      return;
    }

    final result = await _propertyService.getProperty(propertyData.propertyId);
    if (!mounted) return;

    if (result['success'] == true && result['property'] is Property) {
      AppNavigator.push(
        context,
        ViewPropertyScreen(property: result['property'] as Property),
      );
      return;
    }

    AppNavigator.push(context, const PropertiesScreen());
  }

  void _handleViewBookings(PropertyMessageData _) {
    AppNavigator.push(context, const MyScheduleScreen());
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
      builder: (dialogCtx) => CustomAlertDialog(
        title: const Text('Delete Messages'),
        content: Text('Delete ${_selectedMessageIds.length} message(s)?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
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
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to delete messages: $e'),
              backgroundColor: AppColors.danger,
            ),
          );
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
          Expanded(child: _buildMessagesList()),
          AgentChatInputBar(
            onSendMessage: _sendMessage,
            onSendLocation: _sendLocationMessage,
            onSendProperty: _sendPropertyMessage,
            recipientName: widget.participantName,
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
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(FeatherIcons.x),
          onPressed: () => _toggleSelectionMode(),
        ),
        title: Text('${_selectedMessageIds.length} selected'),
        actions: [
          if (_selectedMessageIds.isNotEmpty)
            IconButton(
              icon: const Icon(FeatherIcons.trash2, color: AppColors.danger),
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
                backgroundImage:
                    getResolvedImageProvider(widget.participantImageUrl),
              ),
              if (_isParticipantOnline)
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
                  widget.participantName,
                  style: AppTextStyles.h3.copyWith(fontSize: 16),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  _isParticipantOnline ? 'Online' : 'Client chat',
                  style: AppTextStyles.caption.copyWith(
                    color: _isParticipantOnline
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
          tooltip: 'Report Client',
          onPressed: () => AppNavigator.push(
            context,
            ReportScreen(
              reportedUserId: widget.otherParticipantId,
              reportedName: widget.participantName,
              reportedImageUrl: widget.participantImageUrl,
            ),
          ),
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
                return Message.fromJson(json, _currentUserId!);
              } catch (_) {
                return null;
              }
            })
            .whereType<Message>()
            .toList();

        if (chronological.isEmpty) {
          return const EmptyStateView(
            icon: FeatherIcons.messageSquare,
            title: 'Say hello',
            subtitle:
                'Send a message, share a property, or pin an inspection location.',
          );
        }

        final reversed = chronological.reversed.toList();
        return ListView.builder(
          controller: _scrollController,
          reverse: true,
          padding: EdgeInsets.symmetric(
            horizontal: AppDimens.horizontalPadding(context),
            vertical: 12,
          ),
          itemCount: reversed.length,
          itemBuilder: (context, index) {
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
                if (showDateHeader) ChatDateSeparator(label: currentDay),
                _buildMessageRow(message),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildMessageRow(Message message) {
    final isMe = message.sender == MessageSender.me;
    final isSelected = _selectedMessageIds.contains(message.id);

    return GestureDetector(
      onLongPress: () {
        if (!_isSelectionMode) {
          _toggleSelectionMode(message.id);
        }
      },
      onTap:
          _isSelectionMode ? () => _toggleMessageSelection(message.id) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment:
              isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
          children: [
            if (_isSelectionMode)
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Icon(
                  isSelected ? FeatherIcons.checkCircle : FeatherIcons.circle,
                  size: 20,
                  color: isSelected ? AppColors.primary : AppColors.textMuted,
                ),
              ),
            Flexible(child: _buildBubbleContent(message, isMe)),
          ],
        ),
      ),
    );
  }

  Widget _buildBubbleContent(Message message, bool isMe) {
    if (message.messageType == MessageType.property &&
        message.propertyData != null) {
      final propData = message.propertyData!;
      return AgentPropertyMessageCard(
        title: propData.title,
        type: propData.type,
        location: propData.location,
        price: propData.price,
        beds: propData.beds,
        baths: propData.baths,
        images: propData.images,
        listingType: propData.listingType,
        time: message.time,
        isMe: isMe,
        onViewProperty: () => _handleViewProperty(propData),
        onViewBookings: () => _handleViewBookings(propData),
      );
    }

    if (message.imageUrl != null) {
      return _SpecialMessageCard(message: message, isMe: isMe);
    }

    if (message.messageType == MessageType.location) {
      final coords = _parseLocation(message.text);
      if (coords != null) {
        return LocationMessageTile(
          latitude: coords['lat']!,
          longitude: coords['lon']!,
          time: message.time,
          isMe: isMe,
        );
      }
    }

    return AgentTextMessageBubble(
      text: message.text,
      time: message.time,
      isMe: isMe,
    );
  }

  Map<String, double>? _parseLocation(String text) {
    final match =
        RegExp(r'Location:\s*(-?\d+\.\d+),\s*(-?\d+\.\d+)').firstMatch(text);
    if (match == null) return null;
    final lat = double.tryParse(match.group(1)!);
    final lon = double.tryParse(match.group(2)!);
    if (lat == null || lon == null) return null;
    return {'lat': lat, 'lon': lon};
  }
}

class _SpecialMessageCard extends StatelessWidget {
  final Message message;
  final bool isMe;

  const _SpecialMessageCard({required this.message, required this.isMe});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * 0.76,
      ),
      child: Column(
        crossAxisAlignment:
            isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppDimens.radius),
              border: Border.all(
                color: AppColors.border,
                width: AppDimens.borderWidth,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppDimens.radius),
              child: Stack(
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Image.asset(
                      message.imageUrl!,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      errorBuilder: (_, __, ___) => Container(
                        color: AppColors.surfaceSubtle,
                        child: const Center(
                          child: Icon(
                            FeatherIcons.image,
                            color: AppColors.textMuted,
                            size: 32,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (message.cardTitle != null)
                    Positioned(
                      left: 10,
                      right: 10,
                      bottom: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius:
                              BorderRadius.circular(AppDimens.radiusSmall),
                        ),
                        child: Row(
                          children: [
                            if (message.cardIcon != null) ...[
                              Icon(
                                message.cardIcon!,
                                color: AppColors.textInverse,
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                            ],
                            Expanded(
                              child: Text(
                                message.cardTitle!,
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: AppColors.textInverse,
                                  fontWeight: FontWeight.w600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (message.text.isNotEmpty) ...[
            const SizedBox(height: 6),
            AgentTextMessageBubble(
              text: message.text,
              time: message.time,
              isMe: isMe,
            ),
          ],
        ],
      ),
    );
  }
}
