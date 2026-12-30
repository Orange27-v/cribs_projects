import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/services/agent_review_service.dart';
import 'package:cribs_agents/utils/snackbar_helper.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/app_network_image.dart';
import 'package:cribs_agents/widgets/content_card.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

typedef ReportSubmitter = Future<String> Function({
  String? reportedUserId,
  required String issue,
  String? details,
});

/// Issue reporting screen backed by `POST /api/agent/reports`.
class ReportScreen extends StatefulWidget {
  final String? reportedUserId;
  final String? reportedName;
  final String? reportedImageUrl;
  final ReportSubmitter? submitReport;

  const ReportScreen({
    super.key,
    this.reportedUserId,
    this.reportedName,
    this.reportedImageUrl,
    this.submitReport,
  });

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  static const List<String> _issues = [
    'No response or Ghosting',
    'Rude or unprofessional behavior',
    'Requests for additional payment',
    'Sexual harassment or Inappropriate behavior',
    'Inflated fees',
    'Bribery',
    'Misleading information or bait-and-switch',
    'Other issues',
  ];

  final TextEditingController _detailsController = TextEditingController();
  String? _selectedIssue;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  Future<void> _submitReport() async {
    if (_isSubmitting) return;
    if (_selectedIssue == null) {
      SnackbarHelper.showWarning(context, 'Please select an issue type.');
      return;
    }

    final details = _detailsController.text.trim();
    if (_selectedIssue == 'Other issues' && details.isEmpty) {
      SnackbarHelper.showWarning(
        context,
        'Please describe the issue when selecting "Other issues".',
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final submitter = widget.submitReport ?? AgentReviewService.submitReport;
      final message = await submitter(
        reportedUserId: widget.reportedUserId,
        issue: _selectedIssue!,
        details: details.isNotEmpty ? details : null,
      );
      if (!mounted) return;
      SnackbarHelper.showSuccess(context, message);
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      SnackbarHelper.showError(
        context,
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hPad = AppDimens.horizontalPadding(context);
    final hasReportedUser = (widget.reportedName ?? '').trim().isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppHeaderBar(title: 'Report Issue'),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(hPad, 14, hPad, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ContentCard(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    if (hasReportedUser)
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.border,
                            width: AppDimens.borderWidth,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: AppNetworkImage.avatar(
                          imagePath: widget.reportedImageUrl,
                          width: 46,
                          height: 46,
                        ),
                      )
                    else
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.dangerLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          FeatherIcons.shield,
                          color: AppColors.danger,
                          size: 20,
                        ),
                      ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hasReportedUser
                                ? widget.reportedName!.trim()
                                : 'Safety & Conduct Report',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.h3.copyWith(fontSize: 15.5),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            hasReportedUser
                                ? 'Reporting interaction with this client'
                                : 'Let our trust & safety team investigate an issue.',
                            style: AppTextStyles.bodySmall.copyWith(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              ContentCard(
                title: 'Select Issue',
                child: Column(
                  children: [
                    for (var i = 0; i < _issues.length; i++) ...[
                      InkWell(
                        borderRadius:
                            BorderRadius.circular(AppDimens.radiusSmall),
                        onTap: () =>
                            setState(() => _selectedIssue = _issues[i]),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 11,
                            horizontal: 4,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _selectedIssue == _issues[i]
                                    ? FeatherIcons.checkCircle
                                    : FeatherIcons.flag,
                                size: 18,
                                color: _selectedIssue == _issues[i]
                                    ? AppColors.primary
                                    : AppColors.textMuted,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _issues[i],
                                  style: AppTextStyles.bodyLarge.copyWith(
                                    fontSize: 14,
                                    fontWeight: _selectedIssue == _issues[i]
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: _selectedIssue == _issues[i]
                                        ? AppColors.primary
                                        : AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (i != _issues.length - 1) const Divider(height: 1),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              ContentCard(
                title: 'Additional Context (Optional)',
                child: TextField(
                  controller: _detailsController,
                  maxLines: 3,
                  maxLength: 500,
                  textCapitalization: TextCapitalization.sentences,
                  style: AppTextStyles.bodyLarge.copyWith(fontSize: 14),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: AppColors.surfaceSubtle,
                    hintText:
                        'Share any details that can help our safety team...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppDimens.radius),
                      borderSide: const BorderSide(
                        color: AppColors.border,
                        width: AppDimens.borderWidth,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppDimens.radius),
                      borderSide: const BorderSide(
                        color: AppColors.border,
                        width: AppDimens.borderWidth,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                text: 'Submit Report',
                icon: const Icon(FeatherIcons.send),
                isLoading: _isSubmitting,
                onPressed: _isSubmitting ? null : _submitReport,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
