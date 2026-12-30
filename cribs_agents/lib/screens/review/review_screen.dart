import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/core/utils/formatters.dart';
import 'package:cribs_agents/screens/review/report_screen.dart';
import 'package:cribs_agents/services/agent_review_service.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/app_network_image.dart';
import 'package:cribs_agents/widgets/segmented_pill_bar.dart';
import 'package:cribs_agents/widgets/shimmer_box.dart';
import 'package:cribs_agents/widgets/state_views.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Displays an agent's client ratings, written reviews, and safety reports.
class ReviewScreen extends StatefulWidget {
  final Future<Map<String, dynamic>> Function()? loadReviews;

  const ReviewScreen({super.key, this.loadReviews});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  AgentReviewData? _reviewData;
  bool _isLoading = true;
  String? _error;
  int _selectedTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadReviews();
  }

  Future<void> _loadReviews() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final fetcher = widget.loadReviews ?? AgentReviewService.getMyReviews;
    final result = await fetcher();

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      if (result['success'] == true && result['data'] is AgentReviewData) {
        _reviewData = result['data'] as AgentReviewData;
      } else {
        _error = result['error']?.toString() ?? 'Failed to load reviews';
      }
    });
  }

  Future<void> _openReportScreen() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ReportScreen()),
    );
    if (result == true && mounted) {
      await _loadReviews();
      if (mounted) {
        setState(() => _selectedTabIndex = 1);
      }
    }
  }

  String _resolveAvatarUrl(String? rawPath) {
    if (rawPath == null || rawPath.trim().isEmpty) return '';
    return AppFormatters.resolveStorageUrl(rawPath);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppHeaderBar(
        title: 'Reviews & Reports',
        actions: [
          HeaderCircleAction(
            icon: FeatherIcons.flag,
            tooltip: 'Report an Issue',
            onPressed: _openReportScreen,
          ),
        ],
      ),
      body: _isLoading
          ? _buildLoadingState(context)
          : _error != null
              ? _buildErrorState()
              : _buildContent(context),
    );
  }

  Widget _buildLoadingState(BuildContext context) {
    final hPad = AppDimens.horizontalPadding(context);
    return ListView.separated(
      padding: EdgeInsets.all(hPad),
      itemCount: 4,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, __) => const CardContainer(
        padding: EdgeInsets.all(14),
        child: SkeletonListRow(),
      ),
    );
  }

  Widget _buildErrorState() {
    return CustomRefreshIndicator(
      onRefresh: _loadReviews,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: ErrorStateView(
              title: 'Could not load reviews & reports',
              message: _error ?? 'Failed to load reviews.',
              onRetry: _loadReviews,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    final data = _reviewData!;
    final reviews = data.reviews;
    final reports = data.allReports;
    final hPad = AppDimens.horizontalPadding(context);

    return CustomRefreshIndicator(
      onRefresh: _loadReviews,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(hPad, 14, hPad, 24),
        children: [
          _buildOverviewCard(data, reports.length),
          const SizedBox(height: 14),
          SegmentedPillBar(
            items: [
              SegmentTabItem(
                label: 'Reviews',
                icon: FeatherIcons.star,
                badgeCount: reviews.length,
              ),
              SegmentTabItem(
                label: 'Reports',
                icon: FeatherIcons.flag,
                badgeCount: reports.length,
              ),
            ],
            selectedIndex: _selectedTabIndex,
            onChanged: (index) => setState(() => _selectedTabIndex = index),
          ),
          const SizedBox(height: 14),
          if (_selectedTabIndex == 0)
            ..._buildReviewsSection(reviews)
          else
            ..._buildReportsSection(data),
        ],
      ),
    );
  }

  Widget _buildOverviewCard(AgentReviewData data, int totalReports) {
    final avatarUrl = _resolveAvatarUrl(data.agentImage);
    final total = data.totalReviews > 0 ? data.totalReviews : 1;
    final breakdown = data.ratingBreakdown;
    final double parsedAvg = double.tryParse(data.averageRating) ?? 0.0;

    return CardContainer(
      padding: const EdgeInsets.all(16),
      borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.border,
                    width: AppDimens.borderWidthMedium,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: AppNetworkImage.avatar(
                  imagePath: avatarUrl,
                  width: 54,
                  height: 54,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.agentName.isNotEmpty
                          ? data.agentName
                          : 'Agent Profile',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.h3.copyWith(fontSize: 17),
                    ),
                    if (data.agentLocation.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(
                            FeatherIcons.mapPin,
                            size: 12,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              data.agentLocation,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodySmall.copyWith(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _OverviewMetricChip(
                icon: FeatherIcons.star,
                label: '${data.averageRating} Rating',
                backgroundColor: AppColors.warningLight,
                foregroundColor: AppColors.warning,
              ),
              _OverviewMetricChip(
                icon: FeatherIcons.messageSquare,
                label: '${data.totalReviews} '
                    '${data.totalReviews == 1 ? 'Review' : 'Reviews'}',
                backgroundColor: AppColors.primaryLight,
                foregroundColor: AppColors.primary,
              ),
              _OverviewMetricChip(
                icon: FeatherIcons.flag,
                label: '$totalReports '
                    '${totalReports == 1 ? 'Report' : 'Reports'}',
                backgroundColor: AppColors.surfaceSubtle,
                foregroundColor: AppColors.textPrimary,
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data.averageRating,
                    style: AppTextStyles.displayLarge.copyWith(
                      fontSize: 30,
                      color: AppColors.primary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 4),
                  _StarRow(rating: parsedAvg.round(), size: 13),
                  const SizedBox(height: 4),
                  Text(
                    '${data.totalReviews} total',
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: [
                    for (int star = 5; star >= 1; star--)
                      Padding(
                        padding: EdgeInsets.only(bottom: star == 1 ? 0 : 5),
                        child: _buildRatingBar(
                          '$star',
                          (breakdown['$star'] ?? 0) / total,
                          '${breakdown['$star'] ?? 0}',
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRatingBar(String label, double value, String count) {
    return Row(
      children: [
        SizedBox(
          width: 12,
          child: Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textSecondary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              minHeight: 6,
              value: value.clamp(0.0, 1.0),
              backgroundColor: AppColors.surfaceSubtle,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.warning),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 24,
          child: Text(
            count,
            textAlign: TextAlign.end,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textSecondary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildReviewsSection(List<Review> reviews) {
    if (reviews.isEmpty) {
      return [
        const CardContainer(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: EmptyStateView(
            icon: FeatherIcons.star,
            title: 'No Reviews Yet',
            subtitle:
                'Client ratings and written feedback will appear here once clients review you.',
          ),
        ),
      ];
    }

    return reviews
        .map(
          (review) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _ReviewCard(review: review),
          ),
        )
        .toList();
  }

  List<Widget> _buildReportsSection(AgentReviewData data) {
    final received = data.receivedReports;
    final submitted = data.submittedReports;

    if (received.isEmpty && submitted.isEmpty) {
      return [
        CardContainer(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: EmptyStateView(
            icon: FeatherIcons.shield,
            title: 'No Reports Found',
            subtitle:
                'Safety reports received from clients or submitted by you will appear here.',
            actionLabel: 'Report an Issue',
            onAction: _openReportScreen,
          ),
        ),
      ];
    }

    return [
      if (received.isNotEmpty) ...[
        _SectionLabel(
          title: 'Reports Received',
          count: received.length,
        ),
        const SizedBox(height: 8),
        ...received.map(
          (report) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _ReportCard(report: report),
          ),
        ),
      ],
      if (submitted.isNotEmpty) ...[
        if (received.isNotEmpty) const SizedBox(height: 6),
        _SectionLabel(
          title: 'Reports Submitted by You',
          count: submitted.length,
        ),
        const SizedBox(height: 8),
        ...submitted.map(
          (report) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _ReportCard(report: report),
          ),
        ),
      ],
    ];
  }
}

class _SectionLabel extends StatelessWidget {
  final String title;
  final int count;

  const _SectionLabel({
    required this.title,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.h4.copyWith(fontSize: 14),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '$count',
          style: AppTextStyles.caption.copyWith(
            color: AppColors.textSecondary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _OverviewMetricChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;

  const _OverviewMetricChip({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppDimens.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: foregroundColor),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(
                fontSize: 11.5,
                color: foregroundColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StarRow extends StatelessWidget {
  final int rating;
  final double size;

  const _StarRow({required this.rating, this.size = 14});

  @override
  Widget build(BuildContext context) {
    final clamped = rating.clamp(0, 5);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final filled = index < clamped;
        return Icon(
          Icons.star_rounded,
          size: size + 2,
          color: filled ? AppColors.warning : AppColors.borderMedium,
        );
      }),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final Review review;

  const _ReviewCard({required this.review});

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = (review.reviewerImage != null &&
            review.reviewerImage!.trim().isNotEmpty)
        ? AppFormatters.resolveStorageUrl(review.reviewerImage)
        : '';
    final String? formattedDate = review.createdAt != null
        ? DateFormat('MMM d, yyyy').format(review.createdAt!.toLocal())
        : null;

    return CardContainer(
      padding: const EdgeInsets.all(14),
      borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.border,
                    width: AppDimens.borderWidth,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: AppNetworkImage.avatar(
                  imagePath: resolvedUrl,
                  width: 38,
                  height: 38,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.reviewerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.h4.copyWith(fontSize: 14.5),
                    ),
                    if (formattedDate != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        formattedDate,
                        style: AppTextStyles.caption.copyWith(fontSize: 11),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.warningLight,
                  borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: AppColors.warning,
                      size: 14,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '${review.rating}',
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 11.5,
                        color: AppColors.warning,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            (review.reviewText != null && review.reviewText!.trim().isNotEmpty)
                ? review.reviewText!.trim()
                : 'Rated ${review.rating}/5 without a written comment.',
            style: AppTextStyles.bodyMedium.copyWith(
              color: (review.reviewText != null &&
                      review.reviewText!.trim().isNotEmpty)
                  ? AppColors.textPrimary
                  : AppColors.textMuted,
              fontSize: 13.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  final AgentSafetyReport report;

  const _ReportCard({required this.report});

  @override
  Widget build(BuildContext context) {
    final bool isResolved = report.status == 'resolved';
    final bool isInProgress = report.status == 'in_progress';
    final Color statusBg = isResolved
        ? AppColors.successLight
        : isInProgress
            ? AppColors.infoLight
            : AppColors.warningLight;
    final Color statusFg = isResolved
        ? AppColors.success
        : isInProgress
            ? AppColors.info
            : AppColors.warning;
    final String statusLabel = isResolved
        ? 'Resolved'
        : isInProgress
            ? 'In Progress'
            : 'Pending';

    final String? formattedDate = report.createdAt != null
        ? DateFormat('MMM d, yyyy').format(report.createdAt!.toLocal())
        : null;

    return CardContainer(
      padding: const EdgeInsets.all(14),
      borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: report.isReceived
                            ? AppColors.dangerLight
                            : AppColors.primaryLight,
                        borderRadius:
                            BorderRadius.circular(AppDimens.radiusPill),
                      ),
                      child: Text(
                        report.isReceived
                            ? 'Against Your Profile'
                            : 'Submitted by You',
                        style: AppTextStyles.caption.copyWith(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: report.isReceived
                              ? AppColors.danger
                              : AppColors.primary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius:
                            BorderRadius.circular(AppDimens.radiusPill),
                      ),
                      child: Text(
                        statusLabel,
                        style: AppTextStyles.caption.copyWith(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: statusFg,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  FeatherIcons.flag,
                  size: 16,
                  color: report.isReceived
                      ? AppColors.danger
                      : AppColors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.issue,
                      style: AppTextStyles.h4.copyWith(fontSize: 14.5),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      report.isReceived
                          ? 'Reported by ${report.counterpartyName}'
                          : 'Reported client: ${report.counterpartyName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
          if (report.details != null && report.details!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(AppDimens.radiusSmall),
              ),
              child: Text(
                report.details!.trim(),
                style: AppTextStyles.bodyMedium.copyWith(
                  fontSize: 13,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
          if (formattedDate != null) ...[
            const SizedBox(height: 8),
            Text(
              formattedDate,
              style: AppTextStyles.caption.copyWith(fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }
}
