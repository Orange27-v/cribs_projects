import 'dart:io';

import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/core/utils/formatters.dart';
import 'package:cribs_agents/models/agent_plan.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Shows a platform-aware checkout summary sheet (Google Play + Paystack/Wallet
/// on Android; Paystack Card/Bank + Wallet Balance on iOS).
void showCheckoutSheet({
  required BuildContext context,
  required AgentPlan plan,
  VoidCallback? onPayWithGoogle,
  VoidCallback? onPayWithPaystack,
  VoidCallback? onPayWithWallet,
  double platformFee = 300.0,
}) {
  final double total = plan.price + platformFee;
  final bool isAndroid = !kIsWeb && Platform.isAndroid;

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) => Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.fromLTRB(
        AppDimens.horizontalPadding(context),
        20,
        AppDimens.horizontalPadding(context),
        20 + MediaQuery.paddingOf(sheetContext).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Checkout Summary',
            style: AppTextStyles.h2.copyWith(color: AppColors.primary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(AppDimens.radius),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.18),
                width: AppDimens.borderWidth,
              ),
            ),
            child: Column(
              children: [
                _buildBreakdownRow(
                  'Plan (${plan.name})',
                  AppFormatters.formatNaira(plan.price),
                ),
                const SizedBox(height: 10),
                _buildBreakdownRow(
                  'Platform Fee',
                  AppFormatters.formatNaira(platformFee),
                ),
                const Divider(height: 22),
                _buildBreakdownRow(
                  'Total Amount',
                  AppFormatters.formatNaira(total),
                  isTotal: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'SELECT PAYMENT METHOD',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textMuted,
              letterSpacing: 0.7,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          if (isAndroid && onPayWithGoogle != null) ...[
            PaymentOptionButton(
              icon: FeatherIcons.smartphone,
              title: 'Google Play Billing',
              subtitle: 'Fast one-tap payment via Google Play Store',
              isEnabled: true,
              isPrimary: true,
              onPressed: () {
                Navigator.pop(sheetContext);
                onPayWithGoogle();
              },
            ),
            const SizedBox(height: 10),
          ],
          if (onPayWithPaystack != null) ...[
            PaymentOptionButton(
              icon: FeatherIcons.creditCard,
              title: 'Card / Bank Transfer (Paystack)',
              subtitle: 'Pay securely with debit card, USSD, or bank transfer',
              isEnabled: true,
              isPrimary: !isAndroid || onPayWithGoogle == null,
              onPressed: () {
                Navigator.pop(sheetContext);
                onPayWithPaystack();
              },
            ),
            const SizedBox(height: 10),
          ],
          if (onPayWithWallet != null)
            PaymentOptionButton(
              icon: FeatherIcons.briefcase,
              title: 'Agent Wallet Balance',
              subtitle: 'Pay instantly from your available wallet balance',
              isEnabled: true,
              isPrimary: false,
              onPressed: () {
                Navigator.pop(sheetContext);
                onPayWithWallet();
              },
            ),
          const SizedBox(height: 10),
        ],
      ),
    ),
  );
}

Widget _buildBreakdownRow(
  String label,
  String value, {
  bool isTotal = false,
}) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(
        label,
        style: AppTextStyles.bodyMedium.copyWith(
          fontSize: isTotal ? 14 : 13,
          fontWeight: isTotal ? FontWeight.w700 : FontWeight.w500,
          color: isTotal ? AppColors.primary : AppColors.textSecondary,
        ),
      ),
      Text(
        value,
        style: AppTextStyles.bodyMedium.copyWith(
          fontSize: isTotal ? 15 : 13,
          fontWeight: isTotal ? FontWeight.w700 : FontWeight.w600,
          color: isTotal ? AppColors.primary : AppColors.textPrimary,
        ),
      ),
    ],
  );
}

class PaymentOptionButton extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isEnabled;
  final bool isPrimary;
  final VoidCallback? onPressed;

  const PaymentOptionButton({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isEnabled,
    this.isPrimary = false,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: isEnabled ? onPressed : null,
      borderRadius: BorderRadius.circular(AppDimens.radius),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: isEnabled
              ? (isPrimary ? AppColors.primary : AppColors.surfaceSubtle)
              : AppColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(AppDimens.radius),
          border: Border.all(
            color: isEnabled
                ? (isPrimary ? AppColors.primary : AppColors.border)
                : AppColors.border,
            width: AppDimens.borderWidth,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: isEnabled
                    ? (isPrimary
                        ? AppColors.textInverse.withValues(alpha: 0.2)
                        : AppColors.primaryLight)
                    : AppColors.border,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: isEnabled
                    ? (isPrimary ? AppColors.textInverse : AppColors.primary)
                    : AppColors.textMuted,
                size: 19,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.bodyLarge.copyWith(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: isEnabled
                          ? (isPrimary
                              ? AppColors.textInverse
                              : AppColors.textPrimary)
                          : AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: isEnabled
                          ? (isPrimary
                              ? AppColors.textInverse.withValues(alpha: 0.85)
                              : AppColors.textSecondary)
                          : AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              FeatherIcons.chevronRight,
              color: isEnabled
                  ? (isPrimary ? AppColors.textInverse : AppColors.primary)
                  : AppColors.textMuted,
              size: 17,
            ),
          ],
        ),
      ),
    );
  }
}
