import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:cribs_agents/constants.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:cribs_agents/models/agent_plan.dart';
import 'package:intl/intl.dart';

/// A card widget that displays a subscription plan with its details and features.
class PlanCard extends StatelessWidget {
  final AgentPlan plan;
  final bool isPopular;
  final Color color;
  final bool isCurrentPlan;
  final bool hasActiveSubscription;
  final String? subscriptionEndDate;
  final VoidCallback? onSubscribe;
  final VoidCallback? onViewSubscription;

  const PlanCard({
    super.key,
    required this.plan,
    this.isPopular = false,
    this.color = kPrimaryColor,
    this.isCurrentPlan = false,
    this.hasActiveSubscription = false,
    this.subscriptionEndDate,
    this.onSubscribe,
    this.onViewSubscription,
  });

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      return DateFormat('MMM dd, yyyy').format(date);
    } catch (e) {
      return dateString;
    }
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormatter =
        NumberFormat.currency(symbol: '₦', decimalDigits: 2);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
            border: isCurrentPlan
                ? Border.all(color: AppColors.success, width: 1.5)
                : isPopular
                    ? Border.all(color: color, width: 1.5)
                    : Border.all(
                        color: AppColors.border,
                        width: AppDimens.borderWidth,
                      ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header section
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isCurrentPlan
                      ? AppColors.successLight
                      : color.withValues(alpha: 0.08),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(AppDimens.radiusLarge),
                    topRight: Radius.circular(AppDimens.radiusLarge),
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      plan.name,
                      style: AppTextStyles.h3.copyWith(
                        fontSize: 18,
                        color: isCurrentPlan ? AppColors.success : color,
                      ),
                    ),
                    const SizedBox(height: 8),
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: currencyFormatter.format(plan.price),
                            style: AppTextStyles.h1.copyWith(
                              fontSize: 26,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          TextSpan(
                            text: '/month',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      plan.description,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodySmall,
                    ),
                    // Show expiry date if this is the current plan
                    if (isCurrentPlan && subscriptionEndDate != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                        ),
                        child: Text(
                          'Expires: ${_formatDate(subscriptionEndDate!)}',
                          style: AppTextStyles.caption.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.success,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              // Features section
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    if (plan.features.isNotEmpty)
                      ...plan.features.map((feature) => FeatureItem(
                          feature: feature,
                          color: isCurrentPlan ? AppColors.success : color)),
                    const SizedBox(height: 20),
                    PrimaryButton(
                      text: hasActiveSubscription
                          ? (isCurrentPlan
                              ? 'Current Plan'
                              : 'View Subscription')
                          : 'Subscribe',
                      backgroundColor: isCurrentPlan
                          ? AppColors.success
                          : hasActiveSubscription
                              ? AppColors.textMuted
                              : color,
                      onPressed: hasActiveSubscription
                          ? onViewSubscription
                          : onSubscribe,
                    ),
                    if (hasActiveSubscription && !isCurrentPlan) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Complete current subscription first',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        // Current Plan badge
        if (isCurrentPlan)
          Positioned(
            top: -12,
            right: 0,
            left: 0,
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.success,
                  borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                ),
                child: Text(
                  'CURRENT PLAN',
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textInverse,
                  ),
                ),
              ),
            ),
          )
        // Most Popular badge (only show if not current plan)
        else if (isPopular)
          Positioned(
            top: -12,
            right: 0,
            left: 0,
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                ),
                child: Text(
                  'MOST POPULAR',
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textInverse,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// A widget that displays a feature item with a checkmark icon.
class FeatureItem extends StatelessWidget {
  final String feature;
  final Color color;

  const FeatureItem({
    super.key,
    required this.feature,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(AppDimens.radiusSmall),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(FeatherIcons.check, color: color, size: 13),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                feature,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
