import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/core/utils/formatters.dart';
import 'package:cribs_agents/models/agent_plan.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Displays an agent subscription tier card styled for horizontal carousels.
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
    this.color = AppColors.primary,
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
    } catch (_) {
      return dateString;
    }
  }

  IconData _tierIcon() {
    final normalized = plan.name.toLowerCase();
    if (normalized.contains('premium') || normalized.contains('pro')) {
      return FeatherIcons.award;
    }
    if (isPopular || normalized.contains('standard')) {
      return FeatherIcons.zap;
    }
    return FeatherIcons.shield;
  }

  @override
  Widget build(BuildContext context) {
    final Color accentColor = isCurrentPlan ? AppColors.success : color;
    final bool isHighlighted = isCurrentPlan || isPopular;

    return CardContainer(
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
      borderColor: isHighlighted ? accentColor : AppColors.border,
      borderWidth: isHighlighted ? 1.5 : AppDimens.borderWidthMedium,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PlanCardHeader(
            plan: plan,
            accentColor: accentColor,
            tierIcon: _tierIcon(),
            isPopular: isPopular,
            isCurrentPlan: isCurrentPlan,
            expiryLabel: (isCurrentPlan && subscriptionEndDate != null)
                ? 'Expires ${_formatDate(subscriptionEndDate!)}'
                : null,
          ),
          const Divider(height: 1, thickness: 0.5, color: AppColors.border),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'WHAT\'S INCLUDED',
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 12),
                if (plan.features.isNotEmpty)
                  ...plan.features.map(
                    (feature) => FeatureItem(
                      feature: feature,
                      color: accentColor,
                    ),
                  )
                else
                  FeatureItem(
                    feature: plan.propertyLimit > 0
                        ? 'Publish up to ${plan.propertyLimit} active listings'
                        : 'Full agent listing access',
                    color: accentColor,
                  ),
                const SizedBox(height: 12),
                PrimaryButton(
                  text: hasActiveSubscription
                      ? (isCurrentPlan
                          ? 'Current Plan'
                          : 'View Active Plan')
                      : 'Choose ${plan.name}',
                  icon: Icon(
                    hasActiveSubscription
                        ? (isCurrentPlan
                            ? FeatherIcons.checkCircle
                            : FeatherIcons.eye)
                        : FeatherIcons.arrowRight,
                  ),
                  backgroundColor: isCurrentPlan
                      ? AppColors.success
                      : hasActiveSubscription
                          ? AppColors.textSecondary
                          : accentColor,
                  onPressed: hasActiveSubscription
                      ? onViewSubscription
                      : onSubscribe,
                ),
                if (hasActiveSubscription && !isCurrentPlan) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Complete your current subscription before switching.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanCardHeader extends StatelessWidget {
  final AgentPlan plan;
  final Color accentColor;
  final IconData tierIcon;
  final bool isPopular;
  final bool isCurrentPlan;
  final String? expiryLabel;

  const _PlanCardHeader({
    required this.plan,
    required this.accentColor,
    required this.tierIcon,
    required this.isPopular,
    required this.isCurrentPlan,
    this.expiryLabel,
  });

  @override
  Widget build(BuildContext context) {
    final String? badgeLabel = isCurrentPlan
        ? 'ACTIVE PLAN'
        : isPopular
            ? 'MOST POPULAR'
            : null;
    final IconData badgeIcon =
        isCurrentPlan ? FeatherIcons.check : FeatherIcons.star;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accentColor.withValues(alpha: 0.12),
            accentColor.withValues(alpha: 0.03),
            AppColors.surface,
          ],
          stops: const [0.0, 0.55, 1.0],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(tierIcon, color: accentColor, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  plan.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.h2.copyWith(
                    fontSize: 19,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (badgeLabel != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: accentColor,
                    borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(badgeIcon, size: 11, color: AppColors.textInverse),
                      const SizedBox(width: 4),
                      Text(
                        badgeLabel,
                        style: AppTextStyles.caption.copyWith(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textInverse,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    AppFormatters.formatNaira(plan.price),
                    style: AppTextStyles.displayLarge.copyWith(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '/ month',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          if (plan.propertyLimit > 0 || expiryLabel != null) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (plan.propertyLimit > 0)
                  _HeaderPill(
                    icon: FeatherIcons.home,
                    label: 'Up to ${plan.propertyLimit} listings',
                    backgroundColor: AppColors.surfaceSubtle,
                    foregroundColor: AppColors.textPrimary,
                    borderColor: AppColors.border,
                  ),
                if (expiryLabel != null)
                  _HeaderPill(
                    icon: FeatherIcons.calendar,
                    label: expiryLabel!,
                    backgroundColor: AppColors.successLight,
                    foregroundColor: AppColors.success,
                    borderColor: AppColors.success.withValues(alpha: 0.28),
                  ),
              ],
            ),
          ],
          if (plan.description.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              plan.description,
              style: AppTextStyles.bodyMedium.copyWith(
                fontSize: 13.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HeaderPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color borderColor;

  const _HeaderPill({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppDimens.radiusPill),
        border: Border.all(
          color: borderColor,
          width: AppDimens.borderWidth,
        ),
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
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: foregroundColor,
                letterSpacing: 0.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Clean feature bullet row inside a [PlanCard].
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            margin: const EdgeInsets.only(top: 1),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(FeatherIcons.check, color: color, size: 12),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              feature,
              style: AppTextStyles.bodyMedium.copyWith(
                fontSize: 13.5,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
