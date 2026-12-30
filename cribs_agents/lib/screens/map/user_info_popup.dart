import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/core/utils/formatters.dart';
import 'package:cribs_agents/screens/chat/conversation.dart';
import 'package:cribs_agents/widgets/status_badge.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../services/agent_profile_service.dart';
import '../../services/chat_service.dart';

/// Compact flat Cribs Arena-styled bottom preview card displayed on the agent
/// discovery map when a client marker is tapped.
class AgentInfoPopup extends StatefulWidget {
  final Map<String, dynamic> selectedAgent;
  final VoidCallback onDismiss;
  final AnimationController popupAnimationController;
  final AnimationController closeButtonAnimationController;
  final ChatService? chatService;
  final AgentProfileService? agentProfileService;

  const AgentInfoPopup({
    super.key,
    required this.selectedAgent,
    required this.onDismiss,
    required this.popupAnimationController,
    required this.closeButtonAnimationController,
    this.chatService,
    this.agentProfileService,
  });

  @override
  State<AgentInfoPopup> createState() => _AgentInfoPopupState();
}

class _AgentInfoPopupState extends State<AgentInfoPopup> {
  static const String _placeholderAsset = 'assets/images/default_profile.jpg';

  late Animation<Offset> _slideAnimation;
  late Animation<double> _opacityAnimation;
  late Animation<double> _closeScaleAnimation;

  bool _isDismissing = false;
  bool _isNavigating = false;

  late final ChatService _chatService;
  late final AgentProfileService _agentProfileService;
  Map<String, dynamic>? _agentProfile;

  @override
  void initState() {
    super.initState();
    _chatService = widget.chatService ?? ChatService();
    _agentProfileService = widget.agentProfileService ?? AgentProfileService();

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.18),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: widget.popupAnimationController,
        curve: Curves.easeOutCubic,
      ),
    );

    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: widget.popupAnimationController,
        curve: Curves.easeOut,
      ),
    );

    _closeScaleAnimation = Tween<double>(begin: 1.0, end: 0.9).animate(
      CurvedAnimation(
        parent: widget.closeButtonAnimationController,
        curve: Curves.easeInOut,
      ),
    );

    _fetchAgentProfile();
  }

  Future<void> _fetchAgentProfile() async {
    try {
      final result = await _agentProfileService.getAgentProfile();
      if (mounted && result['success'] == true) {
        setState(() {
          _agentProfile = result['data'] as Map<String, dynamic>?;
        });
      }
    } catch (_) {
      // Handled gracefully when user taps chat before profile resolves.
    }
  }

  void _onCloseButtonPressed() {
    if (_isDismissing || _isNavigating) return;
    setState(() => _isDismissing = true);
    widget.onDismiss();
  }

  String _extractRawAvatar(Map<String, dynamic> user) {
    for (final key in const [
      'image',
      'profile_picture_url',
      'profile_image',
      'avatar',
      'photo_url',
    ]) {
      final value = user[key]?.toString().trim() ?? '';
      if (value.isNotEmpty && value != 'null') {
        return value;
      }
    }
    return '';
  }

  String _formatDistanceBadge(dynamic rawDistance) {
    final numeric = (rawDistance is num)
        ? rawDistance.toDouble()
        : double.tryParse(rawDistance?.toString() ?? '');
    if (numeric == null || numeric <= 0) {
      return '< 1 km away';
    }
    if (numeric < 1) {
      return '${(numeric * 1000).round()} m away';
    }
    return '${numeric.toStringAsFixed(1)} km away';
  }

  Future<void> _handleChatButtonPressed() async {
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
        const SnackBar(content: Text('Client information missing')),
      );
      return;
    }

    setState(() => _isNavigating = true);

    try {
      final data = _agentProfile!['data'];
      if (data == null) {
        throw Exception('Agent profile data is null');
      }

      final agentData = data['agent'];
      final agentInfo = data['agent_information'];
      if (agentData == null || agentInfo == null) {
        throw Exception('Agent or agent information is missing');
      }

      final rawAvatar = _extractRawAvatar(user);
      final conversationId = await _chatService.findOrCreateConversation(
        userId: 'user_${user['id']}',
        agentId: 'agent_${agentData['agent_id']}',
        userName: user['name'] as String? ?? 'User',
        userAvatar: rawAvatar,
        agentName: '${agentData['first_name']} ${agentData['last_name']}',
        agentAvatar: agentInfo['profile_picture_url'] ?? '',
      );

      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ConversationScreen(
            conversationId: conversationId,
            otherParticipantId: 'user_${user['id']}',
            participantName: user['name'] as String? ?? 'User',
            participantImageUrl: rawAvatar,
          ),
        ),
      );
      if (mounted) {
        widget.onDismiss();
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ Failed to start chat: $e');
      }
      if (mounted) {
        setState(() => _isNavigating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to start chat: $e')),
        );
      }
    }
  }

  Widget _buildClientAvatar(String rawAvatar, bool isOnline) {
    final resolvedUrl = AppFormatters.resolveStorageUrl(rawAvatar);
    final hasCustomPhoto = resolvedUrl.startsWith('http') &&
        !rawAvatar.contains('default_profile');

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primaryLight,
            border: Border.all(
              color: AppColors.border,
              width: AppDimens.borderWidth,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: hasCustomPhoto
              ? Image.network(
                  resolvedUrl,
                  width: 54,
                  height: 54,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Image.asset(
                    _placeholderAsset,
                    width: 54,
                    height: 54,
                    fit: BoxFit.cover,
                  ),
                )
              : Image.asset(
                  _placeholderAsset,
                  width: 54,
                  height: 54,
                  fit: BoxFit.cover,
                ),
        ),
        Positioned(
          bottom: 1,
          right: 1,
          child: Container(
            width: 13,
            height: 13,
            decoration: BoxDecoration(
              color: isOnline ? AppColors.success : AppColors.textMuted,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.surface, width: 2),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.selectedAgent;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalMargin = (screenWidth * 0.036).clamp(10.0, 18.0);
    final cardPad = (screenWidth * 0.04).clamp(12.0, AppDimens.cardPadding);

    final isOnline = user['isOnline'] == true;
    final clientName = (user['name']?.toString().trim().isNotEmpty ?? false)
        ? user['name'].toString().trim()
        : 'Nearby Client';
    final locationText =
        (user['location']?.toString().trim().isNotEmpty ?? false)
            ? user['location'].toString().trim()
            : 'Location nearby';
    final rawAvatar = _extractRawAvatar(user);
    final distanceLabel = _formatDistanceBadge(user['distance']);

    return FadeTransition(
      opacity: _opacityAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: Container(
          margin: EdgeInsets.fromLTRB(horizontalMargin, 0, horizontalMargin, 14),
          padding: EdgeInsets.all(cardPad),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
            border: Border.all(
              color: AppColors.border,
              width: AppDimens.borderWidthMedium,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.035),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _buildClientAvatar(rawAvatar, isOnline),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                clientName,
                                style: AppTextStyles.h3.copyWith(fontSize: 16),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (isOnline) ...[
                              const SizedBox(width: 6),
                              const Icon(
                                FeatherIcons.checkCircle,
                                size: 15,
                                color: AppColors.primary,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(
                              FeatherIcons.mapPin,
                              size: 13,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                locationText,
                                style: AppTextStyles.bodySmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  ScaleTransition(
                    scale: _closeScaleAnimation,
                    child: IconButton(
                      onPressed:
                          (_isDismissing || _isNavigating)
                              ? null
                              : _onCloseButtonPressed,
                      icon: const Icon(
                        FeatherIcons.x,
                        size: 19,
                        color: AppColors.textMuted,
                      ),
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Dismiss',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  StatusBadge(
                    icon: FeatherIcons.navigation,
                    text: distanceLabel,
                    color: AppColors.primaryDark,
                    backgroundColor: AppColors.primaryLight,
                  ),
                  StatusBadge(
                    icon: isOnline ? FeatherIcons.radio : FeatherIcons.clock,
                    text: isOnline ? 'Online now' : 'Recently active',
                    color: isOnline ? AppColors.success : AppColors.textSecondary,
                    backgroundColor:
                        isOnline ? AppColors.successLight : AppColors.surfaceSubtle,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed:
                      (_isDismissing || _isNavigating)
                          ? null
                          : _handleChatButtonPressed,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 42),
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.textInverse,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  icon: _isNavigating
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
                          size: 16,
                          color: AppColors.textInverse,
                        ),
                  label: Text(
                    _isNavigating ? 'Opening chat...' : 'Chat with Client',
                    style: AppTextStyles.button.copyWith(
                      color: AppColors.textInverse,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
