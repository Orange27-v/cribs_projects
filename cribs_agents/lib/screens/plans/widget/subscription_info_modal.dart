import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Shows a modal bottom sheet with current subscription information.
void showSubscriptionInfoModal({
  required BuildContext context,
  required String? planName,
  required String? startDate,
  required String? endDate,
}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) => SubscriptionInfoContent(
      planName: planName,
      startDate: startDate,
      endDate: endDate,
    ),
  );
}

/// Content widget for the subscription info modal.
class SubscriptionInfoContent extends StatelessWidget {
  final String? planName;
  final String? startDate;
  final String? endDate;

  const SubscriptionInfoContent({
    super.key,
    this.planName,
    this.startDate,
    this.endDate,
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
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(AppDimens.radiusLarge),
          topRight: Radius.circular(AppDimens.radiusLarge),
        ),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: const BoxDecoration(
              color: AppColors.successLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              FeatherIcons.checkCircle,
              size: 32,
              color: AppColors.success,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Active Subscription',
            style: AppTextStyles.h2.copyWith(fontSize: 20),
          ),
          const SizedBox(height: 6),
          Text(
            'You are subscribed to',
            style: AppTextStyles.bodyMedium,
          ),
          const SizedBox(height: 4),
          Text(
            planName ?? 'Unknown Plan',
            style: AppTextStyles.h3.copyWith(
              fontSize: 18,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(AppDimens.radius),
              border: Border.all(
                color: AppColors.border,
                width: AppDimens.borderWidth,
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Start Date', style: AppTextStyles.bodyMedium),
                    Text(
                      startDate != null ? _formatDate(startDate!) : 'N/A',
                      style: AppTextStyles.h4.copyWith(fontSize: 14),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Expiry Date', style: AppTextStyles.bodyMedium),
                    Text(
                      endDate != null ? _formatDate(endDate!) : 'N/A',
                      style: AppTextStyles.h4.copyWith(
                        fontSize: 14,
                        color: AppColors.warning,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'You can subscribe to a new plan after your current subscription expires.',
            textAlign: TextAlign.center,
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            text: 'Got it',
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}
