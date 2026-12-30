import 'dart:convert';

import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/core/navigation/app_navigator.dart';
import 'package:cribs_arena/services/review_service.dart';
import 'package:cribs_arena/utils/error_handler.dart';
import 'package:cribs_arena/utils/snackbar_helper.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/app_network_image.dart';
import 'package:cribs_arena/widgets/content_card.dart';
import 'package:cribs_arena/widgets/status_badge.dart';
import 'package:cribs_arena/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flash/flash.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ReviewScreen extends StatefulWidget {
  final String agentId;
  final String agentName;
  final String? agentImageUrl;
  final ReviewService? reviewService;

  const ReviewScreen({
    super.key,
    required this.agentId,
    required this.agentName,
    this.agentImageUrl,
    this.reviewService,
  });

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _NoUrlOrPhoneNumberFormatter extends TextInputFormatter {
  static final RegExp _urlRegex = RegExp(
    r'(?:(?:https?|ftp):\/\/)?[\w/\-?=%.]+\.[\w/\-?=%.]+',
    caseSensitive: false,
  );

  static final RegExp _phoneRegex = RegExp(
    r'(\+\d{1,3}[- ]?)?(\(?\d{3}\)?[- ]?){2}\d{4,}',
  );

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.isNotEmpty) {
      if (_urlRegex.hasMatch(newValue.text) ||
          _phoneRegex.hasMatch(newValue.text)) {
        return oldValue;
      }
    }
    return newValue;
  }
}

class _ReviewScreenState extends State<ReviewScreen> {
  static const List<String> _ratingLabels = [
    'Tap a star to rate',
    'Poor',
    'Fair',
    'Good',
    'Very Good',
    'Excellent',
  ];

  int _rating = 0;
  final TextEditingController _reviewController = TextEditingController();
  late final ReviewService _reviewService;
  late final bool _ownsService;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _ownsService = widget.reviewService == null;
    _reviewService = widget.reviewService ?? ReviewService();
  }

  @override
  void dispose() {
    _reviewController.dispose();
    if (_ownsService) _reviewService.dispose();
    super.dispose();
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
    return 'Failed to submit review. Please try again.';
  }

  Future<void> _submitReview() async {
    if (_isSubmitting) return;

    if (_rating < 1) {
      SnackbarHelper.showInfo(
        context,
        'Please select a star rating first.',
        position: FlashPosition.bottom,
      );
      return;
    }

    final reviewText = _reviewController.text.trim();
    if (_NoUrlOrPhoneNumberFormatter._urlRegex.hasMatch(reviewText) ||
        _NoUrlOrPhoneNumberFormatter._phoneRegex.hasMatch(reviewText)) {
      SnackbarHelper.showError(
        context,
        'Review cannot contain URLs or phone numbers.',
        position: FlashPosition.bottom,
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final response = await _reviewService.submitReview(
        agentId: widget.agentId,
        rating: _rating,
        reviewText: reviewText,
      );

      if (!mounted) return;

      if (response.statusCode == 201 || response.statusCode == 200) {
        SnackbarHelper.showSuccess(
          context,
          'Review submitted successfully.',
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
    final agentDisplayName =
        widget.agentName.isNotEmpty ? widget.agentName : 'this agent';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppHeaderBar(
            title: 'Write Review',
            leadingIcon: FeatherIcons.x,
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: AppDimens.screenInsets,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ContentCard(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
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
                            imagePath: widget.agentImageUrl,
                            width: 46,
                            height: 46,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Rate $agentDisplayName',
                                style:
                                    AppTextStyles.h3.copyWith(fontSize: 15.5),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Share honest feedback from your inspection',
                                style: AppTextStyles.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  ContentCard(
                    title: 'Overall Rating',
                    child: Column(
                      children: [
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(5, (index) {
                            final starValue = index + 1;
                            final isActive = starValue <= _rating;
                            return Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 5),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(24),
                                onTap: () =>
                                    setState(() => _rating = starValue),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 140),
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isActive
                                        ? AppColors.warningLight
                                        : AppColors.surfaceSubtle,
                                    border: Border.all(
                                      color: isActive
                                          ? AppColors.warning
                                          : AppColors.border,
                                      width: AppDimens.borderWidth,
                                    ),
                                  ),
                                  child: Icon(
                                    FeatherIcons.star,
                                    size: 20,
                                    color: isActive
                                        ? AppColors.warning
                                        : AppColors.textMuted,
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 12),
                        StatusBadge(
                          text: _ratingLabels[_rating],
                          color: _rating > 0
                              ? AppColors.primary
                              : AppColors.textSecondary,
                          backgroundColor: _rating > 0
                              ? AppColors.primaryLight
                              : AppColors.surfaceSubtle,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  ContentCard(
                    title: 'Your Review (Optional)',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _reviewController,
                          maxLines: 5,
                          maxLength: 500,
                          textCapitalization: TextCapitalization.sentences,
                          inputFormatters: [_NoUrlOrPhoneNumberFormatter()],
                          style: AppTextStyles.bodyLarge,
                          decoration: const InputDecoration(
                            hintText:
                                'How was communication, punctuality, and property accuracy?',
                            filled: true,
                            fillColor: AppColors.surfaceSubtle,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              FeatherIcons.info,
                              size: 13,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Links and phone numbers are blocked to protect user privacy.',
                                style: AppTextStyles.caption,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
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
                  text: 'Submit Review',
                  icon: const Icon(FeatherIcons.send, size: 16),
                  isLoading: _isSubmitting,
                  onPressed: _isSubmitting ? null : _submitReview,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
