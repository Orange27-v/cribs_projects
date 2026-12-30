import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/core/navigation/app_navigator.dart';
import 'package:cribs_arena/core/utils/formatters.dart';
import 'package:cribs_arena/helpers/chat_helper.dart';
import 'package:cribs_arena/models/agent.dart';
import 'package:cribs_arena/models/property.dart';
import 'package:cribs_arena/provider/user_provider.dart';
import 'package:cribs_arena/screens/agents/agent_profile_bottom_sheet.dart';
import 'package:cribs_arena/screens/chat/conversation.dart';
import 'package:cribs_arena/screens/property/property_details_screen.dart';
import 'package:cribs_arena/screens/review/review_screen.dart';
import 'package:cribs_arena/services/chat_service.dart';
import 'package:cribs_arena/services/update_inspection_services.dart';
import 'package:cribs_arena/utils/error_handler.dart';
import 'package:cribs_arena/utils/snackbar_helper.dart';
import 'package:cribs_arena/utils/string_extensions.dart';
import 'package:cribs_arena/widgets/app_network_image.dart';
import 'package:cribs_arena/widgets/status_badge.dart';
import 'package:cribs_arena/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flash/flash.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

/// Clean, scannable appointment card showing agent, property, schedule, fee,
/// and contextual actions without hiding key details behind an accordion.
class ScheduleCard extends StatefulWidget {
  final dynamic booking;
  final VoidCallback? onStatusChanged;
  final UpdateInspectionService updateInspectionService;

  const ScheduleCard({
    super.key,
    required this.booking,
    this.onStatusChanged,
    required this.updateInspectionService,
  });

  @override
  State<ScheduleCard> createState() => ScheduleCardState();
}

class ScheduleCardState extends State<ScheduleCard> {
  late dynamic _booking;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _booking = widget.booking;
  }

  @override
  void didUpdateWidget(covariant ScheduleCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.booking != oldWidget.booking) {
      _booking = widget.booking;
    }
  }

  Future<void> _cancelBooking(String reason) async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      await widget.updateInspectionService.cancelInspection(
        inspectionId: _booking['id'],
        reason: reason,
      );
      if (mounted) {
        widget.onStatusChanged?.call();
        SnackbarHelper.showInfo(
          context,
          'Appointment cancelled.',
          position: FlashPosition.bottom,
        );
      }
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(
          context,
          ErrorHandler.getErrorMessage(e),
          position: FlashPosition.bottom,
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _completeBooking() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      await widget.updateInspectionService.completeInspection(
        inspectionId: _booking['id'],
      );
      if (mounted) {
        widget.onStatusChanged?.call();
        SnackbarHelper.showSuccess(
          context,
          'Appointment marked as completed.',
          position: FlashPosition.bottom,
        );
      }
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(
          context,
          ErrorHandler.getErrorMessage(e),
          position: FlashPosition.bottom,
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _rescheduleBooking(DateTime newDate, TimeOfDay newTime) async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      await widget.updateInspectionService.rescheduleInspection(
        inspectionId: _booking['id'],
        newDate: newDate,
        newTime: newTime,
      );
      if (mounted) {
        widget.onStatusChanged?.call();
        SnackbarHelper.showSuccess(
          context,
          'Appointment rescheduled.',
          position: FlashPosition.bottom,
        );
      }
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(
          context,
          ErrorHandler.getErrorMessage(e),
          position: FlashPosition.bottom,
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _startOrNavigateToChat() async {
    if (!mounted || _booking['agent'] == null) return;
    setState(() => _isLoading = true);

    try {
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      final currentUser = userProvider.user;
      if (currentUser == null) {
        throw Exception('Please log in to message the agent.');
      }

      final rawUserId = currentUser['user_id'];
      if (rawUserId == null) {
        throw Exception('User ID not found. Please log in again.');
      }

      final agent = Agent.fromJson(_booking['agent']);
      final userId = 'user_$rawUserId';
      final agentId = 'agent_${agent.agentId}';

      final property = _booking['property'];
      final propertyTitle = property?['title']?.toString() ?? 'the property';
      final rawDate = _booking['inspection_date'] ?? _booking['booking_date'];
      final bookingDate = rawDate != null
          ? DateFormat('MMM d, yyyy').format(DateTime.parse(rawDate.toString()))
          : '';

      final userAvatarUrl = ChatHelper.getFullImageUrl(
        currentUser['profile_picture_url']?.toString(),
      );
      final agentAvatarUrl = ChatHelper.getFullImageUrl(agent.profileImage);

      final chatService = ChatService();
      final conversationId = await chatService.findOrCreateConversation(
        userId: userId,
        agentId: agentId,
        userName: currentUser['full_name']?.toString() ?? 'You',
        userAvatar: userAvatarUrl,
        agentName: agent.fullName,
        agentAvatar: agentAvatarUrl,
        tags: [
          'Booking Inquiry',
          if (propertyTitle != 'the property') 'Property: $propertyTitle',
          if (bookingDate.isNotEmpty) 'Date: $bookingDate',
        ],
      );

      if (mounted) {
        final prefilledMessage = bookingDate.isNotEmpty
            ? 'Hi! Regarding my inspection for $propertyTitle on $bookingDate.'
            : 'Hi! Regarding my inspection for $propertyTitle.';

        AppNavigator.push(
          context,
          ConversationScreen(
            conversationId: conversationId,
            otherParticipantId: agentId,
            agentName: agent.fullName,
            agentImageUrl: agentAvatarUrl,
            initialMessage: prefilledMessage,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(
          context,
          ErrorHandler.getErrorMessage(e),
          position: FlashPosition.bottom,
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  (Color, Color, IconData) _statusStyle(String status) {
    return switch (status) {
      'completed' => (
          AppColors.success,
          AppColors.successLight,
          FeatherIcons.checkCircle,
        ),
      'cancelled' => (
          AppColors.danger,
          AppColors.dangerLight,
          FeatherIcons.xCircle,
        ),
      'rescheduled' => (
          AppColors.warning,
          AppColors.warningLight,
          FeatherIcons.clock,
        ),
      _ => (
          AppColors.primary,
          AppColors.primaryLight,
          FeatherIcons.calendar,
        ),
    };
  }

  void _openAgentSheet(Agent agent) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AgentProfileBottomSheet(agent: agent),
    );
  }

  void _openPropertyScreen(Property property) {
    AppNavigator.push(
      context,
      PropertyDetailsScreen(property: property),
    );
  }

  void _showDetailsModal({
    required Agent? agent,
    required Property? property,
    required String formattedDate,
    required String formattedTime,
    required num amountNum,
    required String status,
  }) {
    final (statusColor, statusBg, statusIcon) = _statusStyle(status);

    CustomBottomSheet.show(
      context: context,
      initialChildSize: 0.52,
      maxChildSize: 0.85,
      minChildSize: 0.35,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Inspection Details',
                  style: AppTextStyles.h3.copyWith(fontSize: 17),
                ),
              ),
              StatusBadge(
                text: capitalizeString(status),
                color: statusColor,
                backgroundColor: statusBg,
                icon: statusIcon,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(AppDimens.radius),
              border: Border.all(
                color: AppColors.border,
                width: AppDimens.borderWidth,
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(FeatherIcons.calendar,
                        size: 15, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Text('Date', style: AppTextStyles.bodySmall),
                    const Spacer(),
                    Text(
                      formattedDate,
                      style: AppTextStyles.bodyLarge
                          .copyWith(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(FeatherIcons.clock,
                        size: 15, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Text('Time', style: AppTextStyles.bodySmall),
                    const Spacer(),
                    Text(
                      formattedTime,
                      style: AppTextStyles.bodyLarge
                          .copyWith(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(FeatherIcons.creditCard,
                        size: 15, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Text('Fee', style: AppTextStyles.bodySmall),
                    const Spacer(),
                    Text(
                      AppFormatters.formatNaira(amountNum),
                      style: AppTextStyles.h3
                          .copyWith(fontSize: 14.5, color: AppColors.primary),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (agent != null) ...[
            const SizedBox(height: 12),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimens.radius),
                side: const BorderSide(
                  color: AppColors.border,
                  width: AppDimens.borderWidth,
                ),
              ),
              leading: ClipOval(
                child: AppNetworkImage.avatar(
                  imagePath: agent.profileImage,
                  width: 38,
                  height: 38,
                ),
              ),
              title: Text(
                agent.fullName.isNotEmpty ? agent.fullName : 'Verified Agent',
                style: AppTextStyles.h3.copyWith(fontSize: 14),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                'View agent profile & reviews',
                style: AppTextStyles.bodySmall,
              ),
              trailing: const Icon(FeatherIcons.chevronRight, size: 17),
              onTap: () {
                Navigator.of(context).pop();
                _openAgentSheet(agent);
              },
            ),
          ],
          if (property != null) ...[
            const SizedBox(height: 10),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimens.radius),
                side: const BorderSide(
                  color: AppColors.border,
                  width: AppDimens.borderWidth,
                ),
              ),
              leading: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(8),
                ),
                clipBehavior: Clip.antiAlias,
                child: property.images.isNotEmpty
                    ? AppNetworkImage(
                        imagePath: property.images.first,
                        width: 38,
                        height: 38,
                      )
                    : const Icon(FeatherIcons.home,
                        size: 16, color: AppColors.primary),
              ),
              title: Text(
                property.title.isNotEmpty
                    ? property.title
                    : 'Property Inspection',
                style: AppTextStyles.h3.copyWith(fontSize: 14),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                'View property details',
                style: AppTextStyles.bodySmall,
              ),
              trailing: const Icon(FeatherIcons.chevronRight, size: 17),
              onTap: () {
                Navigator.of(context).pop();
                _openPropertyScreen(property);
              },
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final agentMap = _booking['agent'];
    final Agent? agent = agentMap != null ? Agent.fromJson(agentMap) : null;
    final agentName = (agent != null && agent.fullName.isNotEmpty)
        ? agent.fullName
        : 'Unknown Agent';
    final agentSubtitle = (agent?.area?.isNotEmpty == true)
        ? agent!.area!
        : 'Property Inspection';

    final status =
        (_booking['status']?.toString() ?? 'scheduled').toLowerCase();
    final (statusColor, statusBg, statusIcon) = _statusStyle(status);

    final rawDate = _booking['inspection_date']?.toString();
    DateTime? parsedDate;
    if (rawDate != null && rawDate.isNotEmpty) {
      parsedDate = DateTime.tryParse(rawDate);
    }
    final formattedDate =
        parsedDate != null ? DateFormat('EEE, d MMM').format(parsedDate) : 'TBD';
    final formattedTime =
        parsedDate != null ? DateFormat('h:mm a').format(parsedDate) : 'TBD';
    final amountNum = num.tryParse(_booking['amount']?.toString() ?? '0') ?? 0;

    final propertyData = _booking['property'];
    final Property? property =
        propertyData != null ? Property.fromJson(propertyData) : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimens.radius),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDimens.radius),
          onTap: () => _showDetailsModal(
            agent: agent,
            property: property,
            formattedDate: formattedDate,
            formattedTime: formattedTime,
            amountNum: amountNum,
            status: status,
          ),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppDimens.radius),
              border: Border.all(
                color: AppColors.border,
                width: AppDimens.borderWidth,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Agent + Status Badge header (tappable agent opens profile sheet)
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(AppDimens.radiusSmall),
                        onTap: agent == null
                            ? null
                            : () => _openAgentSheet(agent),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.surfaceSubtle,
                                border: Border.all(
                                  color: AppColors.border,
                                  width: AppDimens.borderWidth,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: AppNetworkImage.avatar(
                                imagePath: agent?.profileImage,
                                width: 44,
                                height: 44,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    agentName,
                                    style:
                                        AppTextStyles.h3.copyWith(fontSize: 15),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    agentSubtitle,
                                    style: AppTextStyles.bodySmall,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(
                      text: capitalizeString(status),
                      color: statusColor,
                      backgroundColor: statusBg,
                      icon: statusIcon,
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // 2. Scannable Schedule & Property Summary Box
                Container(
                  padding: const EdgeInsets.all(12),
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
                      if (property != null) ...[
                        InkWell(
                          borderRadius:
                              BorderRadius.circular(AppDimens.radiusSmall),
                          onTap: () => _openPropertyScreen(property),
                          child: Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: AppColors.border,
                                    width: AppDimens.borderWidth,
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: property.images.isNotEmpty
                                    ? AppNetworkImage(
                                        imagePath: property.images.first,
                                        width: 34,
                                        height: 34,
                                      )
                                    : const Icon(
                                        FeatherIcons.home,
                                        size: 16,
                                        color: AppColors.primary,
                                      ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      property.title.isNotEmpty
                                          ? property.title
                                          : 'Property Inspection',
                                      style: AppTextStyles.h3
                                          .copyWith(fontSize: 13.5),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (property.address?.isNotEmpty == true)
                                      Text(
                                        property.address!,
                                        style: AppTextStyles.bodySmall,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                FeatherIcons.chevronRight,
                                size: 15,
                                color: AppColors.textMuted,
                              ),
                            ],
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 10),
                          child: Divider(height: 0.5, thickness: 0.5),
                        ),
                      ],
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          spacing: 12,
                          runSpacing: 6,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  FeatherIcons.calendar,
                                  size: 14,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  formattedDate,
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  FeatherIcons.clock,
                                  size: 14,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  formattedTime,
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              AppFormatters.formatNaira(amountNum),
                              style: AppTextStyles.h3.copyWith(
                                fontSize: 14,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // 3. Horizontally Scrollable Capsule Actions
                if (_isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Center(child: CustomLoadingIndicator()),
                  )
                else ...[
                  if (status == 'cancelled') ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.dangerLight,
                        borderRadius:
                            BorderRadius.circular(AppDimens.radiusSmall),
                      ),
                      child: Text(
                        'Reason: ${_booking['reason_cancellation'] ?? 'No reason provided.'}',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.danger,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  _buildHorizontalActionRow(status, agent),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHorizontalActionRow(String status, Agent? agent) {
    final List<Widget> pills = [];

    if (status == 'cancelled') {
      if (agent != null) {
        pills.add(
          _CardPillAction(
            icon: FeatherIcons.messageCircle,
            label: 'Message Agent',
            color: AppColors.primary,
            onTap: _startOrNavigateToChat,
          ),
        );
      }
    } else if (status == 'completed') {
      if (agent != null) {
        pills.addAll([
          _CardPillAction(
            icon: FeatherIcons.star,
            label: 'Write Review',
            color: AppColors.primary,
            onTap: () => AppNavigator.push(
              context,
              ReviewScreen(
                agentId: agent.agentId,
                agentName: agent.fullName,
                agentImageUrl: agent.profileImage,
              ),
            ),
          ),
          _CardPillAction(
            icon: FeatherIcons.messageCircle,
            label: 'Message Agent',
            color: AppColors.textSecondary,
            onTap: _startOrNavigateToChat,
          ),
        ]);
      }
    } else {
      if (agent != null) {
        pills.add(
          _CardPillAction(
            icon: FeatherIcons.messageCircle,
            label: 'Message',
            color: AppColors.primary,
            onTap: _startOrNavigateToChat,
          ),
        );
      }
      pills.addAll([
        _CardPillAction(
          icon: FeatherIcons.clock,
          label: 'Reschedule',
          color: AppColors.primaryDark,
          onTap: () => _showRescheduleModal(context),
        ),
        _CardPillAction(
          icon: FeatherIcons.check,
          label: 'Complete',
          color: AppColors.success,
          onTap: () => _showCompleteModal(context),
        ),
        _CardPillAction(
          icon: FeatherIcons.x,
          label: 'Cancel',
          color: AppColors.danger,
          onTap: () => _showCancelModal(context),
        ),
      ]);
    }

    if (pills.isEmpty) return const SizedBox.shrink();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < pills.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            pills[i],
          ],
        ],
      ),
    );
  }

  void _showCancelModal(BuildContext context) {
    final reasonController = TextEditingController();
    bool isCancelling = false;
    CustomBottomSheet.show(
      context: context,
      initialChildSize: 0.5,
      maxChildSize: 0.9,
      minChildSize: 0.3,
      child: StatefulBuilder(
        builder: (BuildContext context, StateSetter setModalState) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Cancel Appointment', style: AppTextStyles.h3),
                const SizedBox(height: 14),
                LabeledTextField(
                  controller: reasonController,
                  label: 'Reason for cancellation',
                  hintText: 'Enter reason (optional)',
                  maxLines: 3,
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Keep'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: isCancelling
                          ? const Center(child: CustomLoadingIndicator())
                          : ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.danger,
                                foregroundColor: AppColors.textInverse,
                              ),
                              onPressed: () async {
                                setModalState(() => isCancelling = true);
                                await _cancelBooking(reasonController.text);
                                if (context.mounted) {
                                  Navigator.of(context).pop();
                                }
                              },
                              child: const Text('Confirm Cancel'),
                            ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showRescheduleModal(BuildContext context) {
    DateTime? selectedDate;
    TimeOfDay? selectedTime;
    bool isRescheduling = false;

    CustomBottomSheet.show(
      context: context,
      initialChildSize: 0.5,
      maxChildSize: 0.7,
      minChildSize: 0.4,
      child: StatefulBuilder(
        builder: (BuildContext context, StateSetter setModalState) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Reschedule Appointment', style: AppTextStyles.h3),
              const SizedBox(height: 16),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(AppDimens.radius),
                  border: Border.all(
                    color: AppColors.border,
                    width: AppDimens.borderWidth,
                  ),
                ),
                child: Column(
                  children: [
                    ListTile(
                      title: Text(
                        selectedDate == null
                            ? 'Select Date'
                            : DateFormat('E, d MMM yyyy').format(selectedDate!),
                        style: AppTextStyles.bodyLarge,
                      ),
                      trailing: const Icon(
                        FeatherIcons.calendar,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      onTap: () async {
                        final pickedDate = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now(),
                          firstDate: DateTime.now(),
                          lastDate:
                              DateTime.now().add(const Duration(days: 365)),
                        );
                        if (pickedDate != null) {
                          setModalState(() => selectedDate = pickedDate);
                        }
                      },
                    ),
                    const Divider(height: 0.5, thickness: 0.5),
                    ListTile(
                      title: Text(
                        selectedTime == null
                            ? 'Select Time'
                            : selectedTime!.format(context),
                        style: AppTextStyles.bodyLarge,
                      ),
                      trailing: const Icon(
                        FeatherIcons.clock,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      onTap: () async {
                        final pickedTime = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay.now(),
                        );
                        if (pickedTime != null) {
                          setModalState(() => selectedTime = pickedTime);
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: isRescheduling
                        ? const Center(child: CustomLoadingIndicator())
                        : ElevatedButton(
                            onPressed:
                                (selectedDate != null && selectedTime != null)
                                    ? () async {
                                        setModalState(
                                            () => isRescheduling = true);
                                        await _rescheduleBooking(
                                          selectedDate!,
                                          selectedTime!,
                                        );
                                        if (context.mounted) {
                                          Navigator.of(context).pop();
                                        }
                                      }
                                    : null,
                            child: const Text('Reschedule'),
                          ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  void _showCompleteModal(BuildContext context) {
    bool isCompleting = false;

    CustomBottomSheet.show(
      context: context,
      initialChildSize: 0.34,
      maxChildSize: 0.45,
      minChildSize: 0.25,
      child: StatefulBuilder(
        builder: (BuildContext context, StateSetter setModalState) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Mark as Complete', style: AppTextStyles.h3),
              const SizedBox(height: 10),
              Text(
                'Are you sure you want to mark this appointment as complete?',
                style: AppTextStyles.bodyMedium,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: isCompleting
                        ? const Center(child: CustomLoadingIndicator())
                        : ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.success,
                              foregroundColor: AppColors.textInverse,
                            ),
                            onPressed: () async {
                              setModalState(() => isCompleting = true);
                              await _completeBooking();
                              if (context.mounted) {
                                Navigator.of(context).pop();
                              }
                            },
                            child: const Text('Confirm'),
                          ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CardPillAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _CardPillAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(AppDimens.radiusPill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimens.radiusPill),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimens.radiusPill),
            border: Border.all(
              color: color.withValues(alpha: 0.25),
              width: AppDimens.borderWidth,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13.5, color: color),
              const SizedBox(width: 5),
              Text(
                label,
                style: AppTextStyles.caption.copyWith(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
