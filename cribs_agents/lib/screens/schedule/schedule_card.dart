import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/core/utils/formatters.dart';
import 'package:cribs_agents/provider/agent_provider.dart';
import 'package:cribs_agents/screens/chat/conversation.dart';
import 'package:cribs_agents/screens/schedule/edit_schedule_modal.dart';
import 'package:cribs_agents/services/chat_service.dart';
import 'package:cribs_agents/utils/snackbar_helper.dart';
import 'package:cribs_agents/widgets/app_network_image.dart';
import 'package:cribs_agents/widgets/status_badge.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

/// Scannable flat inspection card with responsive pills, horizontally
/// scrollable action capsules, and tap-to-inspect details sheet.
class ScheduleCard extends StatefulWidget {
  final dynamic inspection;
  const ScheduleCard({super.key, required this.inspection});

  @override
  State<ScheduleCard> createState() => ScheduleCardState();
}

class ScheduleCardState extends State<ScheduleCard> {
  bool get _isInspectionCompleted {
    final status =
        (widget.inspection['status'] ?? '').toString().trim().toLowerCase();
    return status == 'completed';
  }

  Future<void> _startChat() async {
    final user = widget.inspection['user'];
    if (user == null) {
      if (mounted) {
        SnackbarHelper.showError(context, 'Client information not available.');
      }
      return;
    }

    try {
      final agentData =
          Provider.of<AgentProvider>(context, listen: false).agent;
      if (agentData == null) {
        throw Exception('Agent profile not loaded yet.');
      }

      final clientId = user['user_id'] ?? user['id'];
      final clientName =
          '${user['first_name'] ?? ''} ${user['last_name'] ?? ''}'.trim();
      final clientAvatar = user['profile_picture_url']?.toString() ?? '';

      final conversationId = await ChatService().findOrCreateConversation(
        userId: 'user_$clientId',
        agentId: 'agent_${agentData.agentId}',
        userName: clientName.isEmpty ? 'Client' : clientName,
        userAvatar: clientAvatar,
        agentName: '${agentData.firstName} ${agentData.lastName}'.trim(),
        agentAvatar: agentData.profilePictureUrl ?? '',
      );

      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ConversationScreen(
            conversationId: conversationId,
            otherParticipantId: 'user_$clientId',
            participantName: clientName.isEmpty ? 'Client' : clientName,
            participantImageUrl: clientAvatar,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(
          context,
          'Failed to start chat: ${e.toString().replaceFirst('Exception: ', '')}',
        );
      }
    }
  }

  void _openEditSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const EditScheduleModal(),
    );
  }

  void _showInspectionDetailsSheet() {
    final user = widget.inspection['user'];
    final property = widget.inspection['property'];
    final userName = user != null
        ? '${user['first_name'] ?? ''} ${user['last_name'] ?? ''}'.trim()
        : 'Client';
    final title = property?['title']?.toString() ?? 'Property Inspection';
    final address = property?['address']?.toString() ?? 'Address unavailable';
    final formattedDate = _formatDate(widget.inspection['inspection_date']);
    final time = widget.inspection['inspection_time']?.toString() ?? '';
    final amount =
        num.tryParse(widget.inspection['amount']?.toString() ?? '0') ?? 0;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.all(AppDimens.horizontalPadding(context)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(userName, style: AppTextStyles.h2),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _statusBadge(),
                    const SizedBox(width: 8),
                    StatusBadge(
                      text: '${AppFormatters.formatNaira(amount)} Paid',
                      color: AppColors.primary,
                      icon: FeatherIcons.creditCard,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(AppDimens.radius),
                    border: Border.all(
                      color: AppColors.border,
                      width: AppDimens.borderWidth,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppTextStyles.h3.copyWith(fontSize: 15)),
                      const SizedBox(height: 4),
                      Text(address, style: AppTextStyles.bodyMedium),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(
                            FeatherIcons.calendar,
                            size: 14,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '$formattedDate${time.isNotEmpty ? ' • $time' : ''}',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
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
                          Navigator.pop(sheetCtx);
                          _openEditSheet();
                        },
                        icon: const Icon(FeatherIcons.edit2, size: 16),
                        label: const Text('Update Slot'),
                      ),
                    ),
                    if (_isInspectionCompleted) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(sheetCtx);
                            _startChat();
                          },
                          icon: const Icon(FeatherIcons.messageCircle, size: 16),
                          label: const Text('Message'),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatDate(dynamic rawDate) {
    final parsed =
        rawDate != null ? DateTime.tryParse(rawDate.toString()) : null;
    if (parsed == null) return rawDate?.toString() ?? 'TBD';
    return DateFormat('EEE, d MMM').format(parsed);
  }

  StatusBadge _statusBadge() {
    final raw = (widget.inspection['status'] ?? 'scheduled').toString();
    final lower = raw.toLowerCase();
    if (lower == 'completed' || lower == 'confirmed') {
      return StatusBadge(
        text: raw,
        color: AppColors.success,
        icon: FeatherIcons.checkCircle,
      );
    }
    if (lower == 'cancelled' || lower == 'no show') {
      return StatusBadge(
        text: raw,
        color: AppColors.danger,
        icon: FeatherIcons.xCircle,
      );
    }
    if (lower == 'rescheduled') {
      return StatusBadge(
        text: raw,
        color: AppColors.warning,
        icon: FeatherIcons.clock,
      );
    }
    return StatusBadge(
      text: raw,
      color: AppColors.primary,
      icon: FeatherIcons.calendar,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.inspection['user'];
    final property = widget.inspection['property'];
    final userName = user != null
        ? '${user['first_name'] ?? ''} ${user['last_name'] ?? ''}'.trim()
        : 'Client';
    final profilePictureUrl = user?['profile_picture_url']?.toString();
    final propertyTitle = property?['title']?.toString() ?? 'Property';
    final formattedDate = _formatDate(widget.inspection['inspection_date']);
    final time = widget.inspection['inspection_time']?.toString() ?? '';
    final amount =
        num.tryParse(widget.inspection['amount']?.toString() ?? '0') ?? 0;

    return CardContainer(
      margin: const EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimens.radius),
        onTap: _showInspectionDetailsSheet,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.border,
                        width: AppDimens.borderWidth,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: AppNetworkImage.avatar(
                      imagePath: profilePictureUrl,
                      width: 48,
                      height: 48,
                    ),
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
                                userName.isEmpty ? 'Client' : userName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.h3.copyWith(fontSize: 15.5),
                              ),
                            ),
                            const SizedBox(width: 8),
                            _statusBadge(),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              FeatherIcons.home,
                              size: 13,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                propertyTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 12,
                          runSpacing: 4,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  FeatherIcons.calendar,
                                  size: 13,
                                  color: AppColors.textMuted,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '$formattedDate${time.isNotEmpty ? ', $time' : ''}',
                                  style: AppTextStyles.caption.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  FeatherIcons.creditCard,
                                  size: 13,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${AppFormatters.formatNaira(amount)} Paid',
                                  style: AppTextStyles.caption.copyWith(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    if (_isInspectionCompleted) ...[
                      _ActionCapsule(
                        icon: FeatherIcons.messageCircle,
                        label: 'Message Client',
                        isPrimary: true,
                        onTap: _startChat,
                      ),
                      const SizedBox(width: 8),
                    ],
                    _ActionCapsule(
                      icon: FeatherIcons.clock,
                      label: 'Reschedule / Edit',
                      onTap: _openEditSheet,
                    ),
                    const SizedBox(width: 8),
                    _ActionCapsule(
                      icon: FeatherIcons.info,
                      label: 'Details',
                      onTap: _showInspectionDetailsSheet,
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

class _ActionCapsule extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isPrimary;
  final VoidCallback onTap;

  const _ActionCapsule({
    required this.icon,
    required this.label,
    this.isPrimary = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isPrimary ? AppColors.primaryLight : AppColors.surfaceSubtle,
      borderRadius: BorderRadius.circular(AppDimens.radiusPill),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimens.radiusPill),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimens.radiusPill),
            border: Border.all(
              color: isPrimary
                  ? AppColors.primary.withValues(alpha: 0.25)
                  : AppColors.border,
              width: AppDimens.borderWidth,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 13.5,
                color: isPrimary ? AppColors.primary : AppColors.textPrimary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppTextStyles.caption.copyWith(
                  color: isPrimary ? AppColors.primary : AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
