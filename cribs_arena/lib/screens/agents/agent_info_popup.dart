import 'dart:math' show asin, cos, sin, sqrt;

import 'package:cribs_arena/constants.dart';
import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/helpers/chat_helper.dart';
import 'package:cribs_arena/models/agent.dart';
import 'package:cribs_arena/provider/user_provider.dart';
import 'package:cribs_arena/screens/booking/booking_screen.dart';
import 'package:cribs_arena/screens/chat/conversation.dart';
import 'package:cribs_arena/services/chat_service.dart';
import 'package:cribs_arena/services/socket_service.dart';
import 'package:cribs_arena/utils/error_handler.dart';
import 'package:cribs_arena/utils/snackbar_helper.dart';
import 'package:cribs_arena/widgets/app_network_image.dart';
import 'package:cribs_arena/widgets/status_badge.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flash/flash.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AgentInfoPopup extends StatefulWidget {
  final Agent selectedAgent;
  final VoidCallback onDismiss;
  final AnimationController popupAnimationController;
  final AnimationController closeButtonAnimationController;
  final String? propertyTitle;

  const AgentInfoPopup({
    super.key,
    required this.selectedAgent,
    required this.onDismiss,
    required this.popupAnimationController,
    required this.closeButtonAnimationController,
    this.propertyTitle,
  });

  @override
  State<AgentInfoPopup> createState() => _AgentInfoPopupState();
}

class _AgentInfoPopupState extends State<AgentInfoPopup> {
  late Animation<double> _popupScale;
  late Animation<double> _popupOpacity;
  late Animation<double> _closeScale;
  late final ChatService _chatService;
  bool _isCreatingChat = false;

  static const List<String> _rankLabels = [
    'Reliable',
    'Professional',
    'Superstar',
    'Elite',
    'Trusted Partner',
    'Top Rated',
    'Certified Pro',
    'Expert Realtor',
    'Master Agent',
    'Legendary Agent',
  ];

  @override
  void initState() {
    super.initState();
    _chatService = ChatService();
    _popupScale = Tween<double>(begin: 0.9, end: 1.0).animate(
      CurvedAnimation(
        parent: widget.popupAnimationController,
        curve: Curves.easeOutBack,
      ),
    );
    _popupOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: widget.popupAnimationController,
        curve: Curves.easeOut,
      ),
    );
    _closeScale = Tween<double>(begin: 1.0, end: 0.85).animate(
      CurvedAnimation(
        parent: widget.closeButtonAnimationController,
        curve: Curves.easeInOut,
      ),
    );
  }

  void _onClosePressed() {
    widget.closeButtonAnimationController.forward().then((_) {
      widget.closeButtonAnimationController.reverse();
      widget.onDismiss();
    });
  }

  Future<void> _handleChatCreation() async {
    if (_isCreatingChat) return;
    setState(() => _isCreatingChat = true);

    try {
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      if (userProvider.user == null) {
        throw Exception('Please log in to start a conversation.');
      }

      final agentData = {
        'agent_id': widget.selectedAgent.agentId,
        'first_name': widget.selectedAgent.firstName,
        'last_name': widget.selectedAgent.lastName,
        'profile_image': widget.selectedAgent.profileImage,
      };

      final chatData = ChatHelper.constructChatData(
        user: userProvider.user!,
        agent: agentData,
        propertyTitle: widget.propertyTitle,
      );

      if (!ChatHelper.validateChatData(chatData)) {
        throw Exception('Invalid chat details');
      }

      final conversationId = await _chatService.findOrCreateConversation(
        userId: chatData['userId'],
        agentId: chatData['agentId'],
        userName: chatData['userName'],
        userAvatar: chatData['userAvatar'],
        agentName: chatData['agentName'],
        agentAvatar: chatData['agentAvatar'],
        tags: List<String>.from(chatData['tags'] ?? []),
      );

      if (!SocketService.isConnected()) {
        SocketService.connect(chatData['userId']);
      }

      if (mounted) {
        widget.onDismiss();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ConversationScreen(
              conversationId: conversationId,
              otherParticipantId: chatData['agentId'],
              agentName: chatData['agentName'],
              agentImageUrl: chatData['agentAvatar'],
              initialMessage: chatData['initialMessage'],
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error starting chat from agent popup: $e');
      if (mounted) {
        SnackbarHelper.showError(
          context,
          ErrorHandler.getErrorMessage(e),
          position: FlashPosition.bottom,
        );
      }
    } finally {
      if (mounted) setState(() => _isCreatingChat = false);
    }
  }

  double _calculateDistance(
      double lat1, double lon1, double lat2, double lon2) {
    const double earthRadiusKm = 6371.0;
    final dLat = _degreesToRadians(lat2 - lat1);
    final dLon = _degreesToRadians(lon2 - lon1);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_degreesToRadians(lat1)) *
            cos(_degreesToRadians(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    return earthRadiusKm * 2 * asin(sqrt(a));
  }

  double _degreesToRadians(double degrees) =>
      degrees * (3.141592653589793 / 180.0);

  @override
  Widget build(BuildContext context) {
    final agent = widget.selectedAgent;
    final userProvider = Provider.of<UserProvider>(context, listen: false);

    final name =
        agent.fullName.isNotEmpty ? agent.fullName : 'Verified Agent';
    final rankIndex = agent.totalSales ?? 0;
    final rankLabel =
        _rankLabels[rankIndex.clamp(0, _rankLabels.length - 1)];

    double? distanceKm;
    final userLat = userProvider.user?['latitude'];
    final userLng = userProvider.user?['longitude'];
    if (userLat != null &&
        userLng != null &&
        agent.latitude != null &&
        agent.longitude != null) {
      distanceKm = _calculateDistance(
        double.tryParse(userLat.toString()) ?? 0.0,
        double.tryParse(userLng.toString()) ?? 0.0,
        agent.latitude!,
        agent.longitude!,
      );
    }

    final distanceText = distanceKm != null && distanceKm > 0
        ? '${distanceKm.toStringAsFixed(1)} km away'
        : 'Nearby';
    final rating = agent.averageRating ?? 0.0;
    final area = agent.area ?? kLocationNotAvailableText;

    return Positioned.fill(
      child: GestureDetector(
        onTap: widget.onDismiss,
        child: Container(
          color: AppColors.textPrimary.withValues(alpha: 0.45),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Center(
            child: GestureDetector(
              onTap: () {},
              child: AnimatedBuilder(
                animation: widget.popupAnimationController,
                builder: (_, __) {
                  return Transform.scale(
                    scale: _popupScale.value,
                    child: Opacity(
                      opacity: _popupOpacity.value,
                      child: Material(
                        color: AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppDimens.radiusLarge),
                          side: const BorderSide(
                            color: AppColors.border,
                            width: AppDimens.borderWidth,
                          ),
                        ),
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 360),
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  StatusBadge(
                                    text: rankLabel,
                                    color: AppColors.primary,
                                    icon: FeatherIcons.shield,
                                  ),
                                  ScaleTransition(
                                    scale: _closeScale,
                                    child: IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: _onClosePressed,
                                      icon: const Icon(
                                        FeatherIcons.x,
                                        size: 19,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Container(
                                width: 84,
                                height: 84,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.border,
                                    width: AppDimens.borderWidth,
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: AppNetworkImage.avatar(
                                  imagePath: agent.profileImage,
                                  width: 84,
                                  height: 84,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                name,
                                style: AppTextStyles.h2.copyWith(fontSize: 19),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    FeatherIcons.mapPin,
                                    size: 13,
                                    color: AppColors.textMuted,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      '$area · $distanceText',
                                      style: AppTextStyles.bodySmall.copyWith(
                                          color: AppColors.textSecondary),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceSubtle,
                                  borderRadius:
                                      BorderRadius.circular(AppDimens.radius),
                                  border: Border.all(
                                    color: AppColors.border,
                                    width: AppDimens.borderWidth,
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          FeatherIcons.star,
                                          size: 14,
                                          color: AppColors.warning,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          rating.toStringAsFixed(1),
                                          style: AppTextStyles.h3
                                              .copyWith(fontSize: 14),
                                        ),
                                      ],
                                    ),
                                    Container(
                                      width: AppDimens.borderWidth,
                                      height: 18,
                                      color: AppColors.border,
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          FeatherIcons.trendingUp,
                                          size: 14,
                                          color: AppColors.primary,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          '${agent.totalSales ?? 0} deals',
                                          style: AppTextStyles.h3
                                              .copyWith(fontSize: 14),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () {
                                        widget.onDismiss();
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                BookingScreen(agent: agent),
                                          ),
                                        );
                                      },
                                      icon: const Icon(FeatherIcons.calendar,
                                          size: 16),
                                      label: const Text('Book'),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: _isCreatingChat
                                          ? null
                                          : _handleChatCreation,
                                      icon: _isCreatingChat
                                          ? const SizedBox(
                                              width: 15,
                                              height: 15,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: AppColors.textInverse,
                                              ),
                                            )
                                          : const Icon(
                                              FeatherIcons.messageCircle,
                                              size: 16),
                                      label: Text(_isCreatingChat
                                          ? 'Opening...'
                                          : 'Chat'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
