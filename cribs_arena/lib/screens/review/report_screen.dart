import 'dart:convert';

import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/core/navigation/app_navigator.dart';
import 'package:cribs_arena/models/agent.dart';
import 'package:cribs_arena/services/report_service.dart';
import 'package:cribs_arena/services/user_service.dart';
import 'package:cribs_arena/utils/error_handler.dart';
import 'package:cribs_arena/utils/snackbar_helper.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/app_network_image.dart';
import 'package:cribs_arena/widgets/content_card.dart';
import 'package:cribs_arena/widgets/settings_kit.dart';
import 'package:cribs_arena/widgets/state_views.dart';
import 'package:cribs_arena/widgets/status_badge.dart';
import 'package:cribs_arena/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flash/flash.dart';
import 'package:flutter/material.dart';

const List<String> _kReportIssues = [
  'No response or Ghosting',
  'Rude or unprofessional behavior',
  'Requests for additional payment',
  'Sexual harassment or Inappropriate behavior',
  'Inflated fees',
  'Bribery',
  'Bait-and-switch (property shown is different from the one listed)',
  'Other issues',
];

class ReportScreen extends StatefulWidget {
  final String agentId;
  final Agent? initialAgent;
  final ReportService? reportService;
  final UserService? userService;

  const ReportScreen({
    super.key,
    required this.agentId,
    this.initialAgent,
    this.reportService,
    this.userService,
  });

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  late final ReportService _reportService;
  late final UserService _userService;
  late final bool _ownsReportService;
  late final bool _ownsUserService;
  final TextEditingController _detailsController = TextEditingController();

  late Future<Agent> _agentFuture;
  String? _selectedIssue;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _ownsReportService = widget.reportService == null;
    _ownsUserService = widget.userService == null;
    _reportService = widget.reportService ?? ReportService();
    _userService = widget.userService ?? UserService();
    _agentFuture = widget.initialAgent != null
        ? Future.value(widget.initialAgent!)
        : _fetchAgentDetails();
  }

  @override
  void dispose() {
    _detailsController.dispose();
    if (_ownsReportService) _reportService.dispose();
    if (_ownsUserService) _userService.dispose();
    super.dispose();
  }

  Future<Agent> _fetchAgentDetails() async {
    final agentData = await _userService
        .fetchAgentDetails(widget.agentId)
        .timeout(const Duration(seconds: 15));
    final payload = agentData['data'] ?? agentData;
    if (payload is! Map<String, dynamic>) {
      throw Exception('Invalid agent response');
    }
    return Agent.fromJson(payload);
  }

  void _retryLoadAgent() {
    setState(() {
      _agentFuture = _fetchAgentDetails();
    });
  }

  String _extractErrorMessage(String responseBody) {
    try {
      final decoded = jsonDecode(responseBody);
      if (decoded is Map<String, dynamic>) {
        if (decoded['message'] != null) {
          return decoded['message'].toString();
        }
        for (final entry in decoded.entries) {
          final val = entry.value;
          if (val is List && val.isNotEmpty) {
            return val.first.toString();
          }
        }
      }
    } catch (_) {}
    return 'Failed to submit report. Please try again.';
  }

  Future<void> _submitReport() async {
    if (_isSubmitting) return;
    final issue = _selectedIssue;
    if (issue == null) {
      SnackbarHelper.showInfo(
        context,
        'Please select a reason for reporting.',
        position: FlashPosition.bottom,
      );
      return;
    }

    final details = _detailsController.text.trim();
    if (issue == 'Other issues' && details.isEmpty) {
      SnackbarHelper.showInfo(
        context,
        'Please describe the issue before submitting.',
        position: FlashPosition.bottom,
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final response = await _reportService.submitReport(
        agentId: widget.agentId,
        issue: issue,
        details: details.isEmpty ? null : details,
      );

      if (!mounted) return;

      if (response.statusCode == 201 || response.statusCode == 200) {
        SnackbarHelper.showSuccess(
          context,
          'Report submitted. Our team will review it shortly.',
          position: FlashPosition.bottom,
        );
        AppNavigator.safePop(context, result: true);
      } else {
        SnackbarHelper.showError(
          context,
          _extractErrorMessage(response.body),
          position: FlashPosition.bottom,
        );
      }
    } catch (e) {
      if (!mounted) return;
      SnackbarHelper.showError(
        context,
        ErrorHandler.getErrorMessage(e),
        position: FlashPosition.bottom,
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppHeaderBar(
            title: 'Report Agent',
            leadingIcon: FeatherIcons.x,
          ),
          Expanded(
            child: FutureBuilder<Agent>(
              future: _agentFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingIndicatorView(
                    message: 'Loading agent details...',
                  );
                }

                if (snapshot.hasError) {
                  return ErrorStateView(
                    message: ErrorHandler.getErrorMessage(snapshot.error),
                    onRetry: _retryLoadAgent,
                  );
                }

                if (!snapshot.hasData) {
                  return ErrorStateView(
                    message: 'Agent details unavailable.',
                    onRetry: _retryLoadAgent,
                  );
                }

                return _buildBody(snapshot.data!);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(Agent agent) {
    final bool isOtherSelected = _selectedIssue == 'Other issues';
    final bool canSubmit = _selectedIssue != null &&
        (!isOtherSelected || _detailsController.text.trim().isNotEmpty);

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: AppDimens.screenInsets,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _AgentInfoCard(agent: agent),
                const SizedBox(height: 16),
                SettingsGroup(
                  label: 'Select an Issue',
                  children: List.generate(_kReportIssues.length, (index) {
                    final issue = _kReportIssues[index];
                    final isSelected = _selectedIssue == issue;
                    return InkWell(
                      onTap: () => setState(() => _selectedIssue = issue),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 13),
                        child: Row(
                          children: [
                            Icon(
                              isSelected
                                  ? FeatherIcons.checkCircle
                                  : FeatherIcons.circle,
                              size: 18,
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.textMuted,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                issue,
                                style: AppTextStyles.bodyLarge.copyWith(
                                  fontSize: 14,
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 14),
                ContentCard(
                  title: isOtherSelected
                      ? 'Describe the Issue (Required)'
                      : 'Additional Details (Optional)',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _detailsController,
                        onChanged: (_) => setState(() {}),
                        maxLines: 4,
                        maxLength: 500,
                        textCapitalization: TextCapitalization.sentences,
                        style: AppTextStyles.bodyLarge,
                        decoration: InputDecoration(
                          hintText: isOtherSelected
                              ? 'Explain what happened in detail...'
                              : 'Provide extra context for our safety team...',
                          filled: true,
                          fillColor: AppColors.surfaceSubtle,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            FeatherIcons.shield,
                            size: 13,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Reports are confidential and reviewed by Cribs Arena moderation.',
                              style: AppTextStyles.caption,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
        Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(
              top: BorderSide(
                color: AppColors.border,
                width: AppDimens.borderWidth,
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimens.screenPaddingH,
                10,
                AppDimens.screenPaddingH,
                10,
              ),
              child: PrimaryButton(
                text: 'Submit Report',
                icon: const Icon(FeatherIcons.send, size: 16),
                isLoading: _isSubmitting,
                onPressed: (_isSubmitting || !canSubmit) ? null : _submitReport,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AgentInfoCard extends StatelessWidget {
  final Agent agent;

  const _AgentInfoCard({required this.agent});

  @override
  Widget build(BuildContext context) {
    final fullName =
        agent.fullName.isNotEmpty ? agent.fullName : 'Verified Agent';
    final rating = agent.averageRating?.toStringAsFixed(1) ?? '0.0';
    final reviewsCount = agent.totalReviews ?? 0;

    return ContentCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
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
              imagePath: agent.profileImage,
              width: 48,
              height: 48,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fullName,
                  style: AppTextStyles.h3.copyWith(fontSize: 15.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    StatusBadge(
                      text: rating,
                      icon: FeatherIcons.star,
                      color: AppColors.warning,
                    ),
                    StatusBadge(
                      text: '$reviewsCount reviews',
                      color: AppColors.textSecondary,
                      backgroundColor: AppColors.surfaceSubtle,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
