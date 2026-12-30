import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/core/utils/formatters.dart';
import 'package:cribs_arena/widgets/content_card.dart';
import 'package:cribs_arena/widgets/settings_kit.dart';
import 'package:cribs_arena/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class PaymentWidget extends StatelessWidget {
  final int payeeId;
  final String agentName;
  final String agentImageUrl;
  final double bookingFee;
  final double platformFee;
  final DateTime? selectedDate;
  final TimeOfDay? selectedTime;
  final VoidCallback? onPay;
  final bool isProcessing;

  const PaymentWidget({
    super.key,
    required this.payeeId,
    required this.agentName,
    required this.agentImageUrl,
    required this.bookingFee,
    required this.platformFee,
    this.selectedDate,
    this.selectedTime,
    this.onPay,
    this.isProcessing = false,
  });

  @override
  Widget build(BuildContext context) {
    final total = bookingFee + platformFee;
    final dateStr = selectedDate != null
        ? DateFormat('EEE, MMM d, yyyy').format(selectedDate!)
        : 'Not selected';
    final timeStr =
        selectedTime != null ? selectedTime!.format(context) : 'Not selected';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsGroup(
          label: 'Appointment Summary',
          padding: const EdgeInsets.all(14),
          children: [
            Column(
              children: [
                _BreakdownRow(
                  icon: FeatherIcons.user,
                  label: 'Agent',
                  value: agentName.isNotEmpty ? agentName : 'Verified Agent',
                ),
                const SizedBox(height: 10),
                _BreakdownRow(
                  icon: FeatherIcons.calendar,
                  label: 'Date',
                  value: dateStr,
                ),
                const SizedBox(height: 10),
                _BreakdownRow(
                  icon: FeatherIcons.clock,
                  label: 'Time',
                  value: timeStr,
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        SettingsGroup(
          label: 'Payment Breakdown',
          padding: const EdgeInsets.all(14),
          children: [
            Column(
              children: [
                _BreakdownRow(
                  label: 'Inspection Fee',
                  value: AppFormatters.formatNaira(bookingFee),
                ),
                const SizedBox(height: 10),
                _BreakdownRow(
                  label: 'Service Fee',
                  value: AppFormatters.formatNaira(platformFee),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(height: 0.5, thickness: 0.5),
                ),
                _BreakdownRow(
                  label: 'Total Amount',
                  value: AppFormatters.formatNaira(total),
                  isTotal: true,
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),
        ContentCard(
          backgroundColor: AppColors.primaryLight,
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              const Icon(
                FeatherIcons.lock,
                size: 16,
                color: AppColors.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Secured by Paystack. Your inspection slot is confirmed immediately after payment.',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.primaryDark,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (onPay != null) ...[
          const SizedBox(height: 16),
          PrimaryButton(
            text: isProcessing
                ? 'Processing Payment...'
                : 'Pay ${AppFormatters.formatNaira(total)} Now',
            icon: const Icon(FeatherIcons.lock, size: 16),
            isLoading: isProcessing,
            onPressed: isProcessing ? null : onPay,
          ),
        ],
        const SizedBox(height: AppDimens.screenPaddingV),
      ],
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  final IconData? icon;
  final String label;
  final String value;
  final bool isTotal;

  const _BreakdownRow({
    this.icon,
    required this.label,
    required this.value,
    this.isTotal = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: 14, color: AppColors.textMuted),
          const SizedBox(width: 6),
        ],
        Expanded(
          child: Text(
            label,
            style: isTotal
                ? AppTextStyles.h3.copyWith(fontSize: 15)
                : AppTextStyles.bodyMedium,
          ),
        ),
        Text(
          value,
          style: isTotal
              ? AppTextStyles.h2.copyWith(
                  fontSize: 18,
                  color: AppColors.primary,
                )
              : AppTextStyles.bodyLarge.copyWith(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
        ),
      ],
    );
  }
}
