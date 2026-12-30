import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/screens/chat/conversation.dart';
import 'package:cribs_agents/widgets/app_network_image.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../services/agent_profile_service.dart';
import '../../services/chat_service.dart';

class AgentInfoPopup extends StatefulWidget {
  final Map<String, dynamic> selectedAgent;
  final VoidCallback onDismiss;
  final AnimationController popupAnimationController;
  final AnimationController closeButtonAnimationController;

  const AgentInfoPopup({
    super.key,
    required this.selectedAgent,
    required this.onDismiss,
    required this.popupAnimationController,
    required this.closeButtonAnimationController,
  });

  @override
  State<AgentInfoPopup> createState() => _AgentInfoPopupState();
}

class _AgentInfoPopupState extends State<AgentInfoPopup>
    with TickerProviderStateMixin {
  late Animation<double> _popupScaleAnimation;
  late Animation<double> _popupOpacityAnimation;
  late Animation<double> _closeButtonScaleAnimation;
  bool _isDismissing = false;
  bool _isNavigating = false;

  late AnimationController _glowController;
  late Animation<double> _glowAnimation;

  final ChatService _chatService = ChatService();
  final AgentProfileService _agentProfileService = AgentProfileService();
  Map<String, dynamic>? _agentProfile;

  @override
  void initState() {
    super.initState();

    _popupScaleAnimation = Tween<double>(begin: 0.7, end: 1.0).animate(
      CurvedAnimation(
        parent: widget.popupAnimationController,
        curve: Curves.elasticOut,
      ),
    );

    _popupOpacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: widget.popupAnimationController,
        curve: Curves.easeOut,
      ),
    );

    _closeButtonScaleAnimation = Tween<double>(begin: 1.0, end: 0.9).animate(
      CurvedAnimation(
        parent: widget.closeButtonAnimationController,
        curve: Curves.easeInOut,
      ),
    );

    // Initialize glow animation for online indicator
    _glowController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _glowAnimation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(
        parent: _glowController,
        curve: Curves.easeInOut,
      ),
    );

    _glowController.repeat(reverse: true);

    _fetchAgentProfile();
  }

  Future<void> _fetchAgentProfile() async {
    final result = await _agentProfileService.getAgentProfile();
    if (mounted && result['success']) {
      setState(() {
        _agentProfile = result['data'];
      });
    }
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  void _onCloseButtonPressed() {
    if (_isDismissing || _isNavigating) return;

    setState(() {
      _isDismissing = true;
    });

    widget.onDismiss();
  }

  void _handleChatButtonPressed() async {
    if (_isDismissing || _isNavigating) return;

    if (_agentProfile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Agent profile not loaded yet')),
      );
      return;
    }

    final user = widget.selectedAgent;
    if (user['id'] == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User information missing')),
      );
      return;
    }

    setState(() {
      _isNavigating = true;
    });

    try {
      // Access the data structure correctly
      final data = _agentProfile!['data'];
      if (data == null) {
        throw Exception('Agent profile data is null');
      }

      final agentData = data['agent'];
      final agentInfo = data['agent_information'];

      if (agentData == null || agentInfo == null) {
        throw Exception('Agent or agent information is missing');
      }

      if (kDebugMode) {
        debugPrint('💬 Starting chat from user info popup');
        debugPrint('   User ID: user_${user['id']}');
        debugPrint('   Agent ID: agent_${agentData['agent_id']}');
      }

      final conversationId = await _chatService.findOrCreateConversation(
        userId: 'user_${user['id']}', // ✅ Add 'user_' prefix
        agentId: 'agent_${agentData['agent_id']}', // ✅ Add 'agent_' prefix
        userName: user['name'] as String? ?? 'User',
        userAvatar: user['image'] as String? ?? '',
        agentName: '${agentData['first_name']} ${agentData['last_name']}',
        agentAvatar: agentInfo['profile_picture_url'] ?? '',
      );

      if (kDebugMode) {
        debugPrint('✅ Conversation created/found: $conversationId');
      }

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ConversationScreen(
              conversationId: conversationId,
              otherParticipantId: 'user_${user['id']}', // ✅ Add 'user_' prefix
              participantName: user['name'] as String? ?? 'User',
              participantImageUrl: user['image'] as String? ?? '',
            ),
          ),
        ).then((_) {
          // After navigation completes, dismiss the popup
          if (mounted) {
            widget.onDismiss();
          }
        });
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ Failed to start chat: $e');
      }
      if (mounted) {
        setState(() {
          _isNavigating = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to start chat: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final isOnline = widget.selectedAgent['isOnline'] == true;

    return Positioned.fill(
      child: Material(
        color: Colors.transparent,
        child: GestureDetector(
          onTap: (_isDismissing || _isNavigating) ? null : widget.onDismiss,
          behavior: HitTestBehavior.opaque,
          child: Container(
            width: screenSize.width,
            height: screenSize.height,
            color: AppColors.overlay,
            child: Center(
              child: GestureDetector(
                onTap: () {},
                child: AnimatedBuilder(
                  animation: widget.popupAnimationController,
                  builder: (context, child) {
                    final scale = _popupScaleAnimation.value.clamp(0.1, 1.0);
                    final opacity = _popupOpacityAnimation.value.clamp(
                      0.0,
                      1.0,
                    );

                    return Transform.scale(
                      scale: scale,
                      child: Opacity(
                        opacity: opacity,
                        child: Container(
                          width: screenSize.width * 0.9,
                          constraints: BoxConstraints(
                            minWidth: 200,
                            maxWidth: 380,
                            maxHeight: screenSize.height * 0.7,
                          ),
                          child: Material(
                            elevation: 0,
                            borderRadius:
                                BorderRadius.circular(AppDimens.radiusLarge),
                            color: AppColors.surface,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(18),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(
                                      AppDimens.radiusLarge,
                                    ),
                                    border: Border.all(
                                      color: AppColors.border,
                                      width: AppDimens.borderWidth,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          Container(
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: AppColors.primary,
                                                width: 2.5,
                                              ),
                                            ),
                                            clipBehavior: Clip.antiAlias,
                                            child: AppNetworkImage.avatar(
                                              imagePath: widget
                                                  .selectedAgent['image']
                                                  ?.toString(),
                                              width: 60,
                                              height: 60,
                                            ),
                                          ),
                                          const SizedBox(width: 14),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  widget.selectedAgent['name']
                                                          ?.toString() ??
                                                      'Client',
                                                  style: AppTextStyles.h3
                                                      .copyWith(fontSize: 17),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                                const SizedBox(height: 5),
                                                Row(
                                                  children: [
                                                    const Icon(
                                                      FeatherIcons.mapPin,
                                                      color:
                                                          AppColors.textMuted,
                                                      size: 14,
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Expanded(
                                                      child: Text(
                                                        widget.selectedAgent[
                                                                    'location']
                                                                ?.toString() ??
                                                            'Location not available',
                                                        style: AppTextStyles
                                                            .bodySmall,
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 18),
                                      PrimaryButton(
                                        text: 'Chat',
                                        isLoading: _isNavigating,
                                        icon: const Icon(
                                          FeatherIcons.messageCircle,
                                          size: 17,
                                        ),
                                        onPressed:
                                            (_isDismissing || _isNavigating)
                                                ? null
                                                : _handleChatButtonPressed,
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          AnimatedBuilder(
                                            animation: _glowController,
                                            builder: (context, child) {
                                              return Container(
                                                width: 8,
                                                height: 8,
                                                decoration: BoxDecoration(
                                                  color: isOnline
                                                      ? AppColors.success
                                                      : AppColors.textMuted,
                                                  shape: BoxShape.circle,
                                                  boxShadow: isOnline
                                                      ? [
                                                          BoxShadow(
                                                            color: AppColors
                                                                .success
                                                                .withValues(
                                                              alpha: 0.35 *
                                                                  _glowAnimation
                                                                      .value,
                                                            ),
                                                            blurRadius: 6 *
                                                                _glowAnimation
                                                                    .value,
                                                          ),
                                                        ]
                                                      : null,
                                                ),
                                              );
                                            },
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            'Close to you',
                                            style: AppTextStyles.bodySmall,
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.primaryLight,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                AppDimens.radiusPill,
                                              ),
                                            ),
                                            child: Text(
                                              '${widget.selectedAgent['distance'] ?? '< 1'} km',
                                              style: AppTextStyles.caption
                                                  .copyWith(
                                                color: AppColors.primary,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                if (!_isNavigating)
                                  Positioned(
                                    top: -10,
                                    right: -10,
                                    child: AnimatedBuilder(
                                      animation:
                                          widget.closeButtonAnimationController,
                                      builder: (context, child) {
                                        return Transform.scale(
                                          scale:
                                              _closeButtonScaleAnimation.value,
                                          child: CircularIconButton(
                                            icon: FeatherIcons.x,
                                            iconColor: AppColors.textPrimary,
                                            iconSize: 16,
                                            padding: 6,
                                            onPressed: _onCloseButtonPressed,
                                          ),
                                        );
                                      },
                                    ),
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
      ),
    );
  }
}
