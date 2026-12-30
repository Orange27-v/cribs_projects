import 'dart:convert';

import 'package:cribs_agents/constants.dart';
import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/services/token_storage_service.dart';
import 'package:cribs_agents/utils/snackbar_helper.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/app_network_image.dart';
import 'package:cribs_agents/widgets/content_card.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

/// Issue reporting screen backed by `POST /api/agent/reports`.
class ReportScreen extends StatefulWidget {
  final String? reportedUserId;
  final String? reportedName;
  final String? reportedImageUrl;

  const ReportScreen({
    super.key,
    this.reportedUserId,
    this.reportedName,
    this.reportedImageUrl,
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

    setState(() => _isSubmitting = true);
    try {
      final token = await TokenStorageService().getToken();
      if (token == null || token.isEmpty) {
        throw Exception('Please sign in again to submit a report.');
      }

      final parsedReportedId = int.tryParse(
        (widget.reportedUserId ?? '').replaceAll(RegExp(r'\D'), ''),
      );

      final response = await http
          .post(
            Uri.parse('$kAgentBaseUrl/reports'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              if (parsedReportedId != null)
                'reported_user_id': parsedReportedId,
              'issue': _selectedIssue,
              if (_detailsController.text.trim().isNotEmpty)
                'details': _detailsController.text.trim(),
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (!mounted) return;
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode >= 200 && response.statusCode < 300) {
        SnackbarHelper.showSuccess(
          context,
          body['message']?.toString() ?? 'Report submitted. Our team will review it.',
        );
        Navigator.of(context).pop(true);
      } else {
        throw Exception(body['message']?.toString() ?? 'Could not submit report.');
      }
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

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppHeaderBar(title: 'Report Issue'),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(hPad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if ((widget.reportedName ?? '').isNotEmpty) ...[
              ContentCard(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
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
                        width: 44,
                        height: 44,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.reportedName!,
                            style: AppTextStyles.h3.copyWith(fontSize: 15),
                          ),
                          Text(
                            'Reporting interaction with this client',
                            style: AppTextStyles.bodySmall.copyWith(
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
            ],
            ContentCard(
              title: 'Select Issue',
              child: Column(
                children: [
                  for (var i = 0; i < _issues.length; i++) ...[
                    InkWell(
                      borderRadius: BorderRadius.circular(AppDimens.radiusSmall),
                      onTap: () => setState(() => _selectedIssue = _issues[i]),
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
                style: AppTextStyles.bodyLarge,
                decoration: const InputDecoration(
                  hintText: 'Share any details that can help our safety team...',
                ),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _isSubmitting ? null : _submitReport,
              child: _isSubmitting
                  ? const CustomLoadingIndicator(
                      size: 20,
                      strokeWidth: 2.2,
                      color: AppColors.textInverse,
                    )
                  : const Text('Submit Report'),
            ),
          ],
        ),
      ),
    );
  }
}
