import 'package:cribs_agents/widgets/currency_input_well.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Nelo-styled deposit amount panel + 3x2 preset grid with live minimum credit validation.
class DepositAmountInput extends StatelessWidget {
  final TextEditingController controller;
  final double platformFee;
  final double currentAmount;
  final double? availableBalance;
  final bool isLoadingBalance;
  final ValueChanged<double>? onPresetSelected;

  static const List<double> _presets = [
    2000,
    5000,
    10000,
    20000,
    25000,
    50000,
  ];

  const DepositAmountInput({
    super.key,
    required this.controller,
    this.platformFee = 0.0,
    this.currentAmount = 0.0,
    this.availableBalance,
    this.isLoadingBalance = false,
    this.onPresetSelected,
  });

  @override
  Widget build(BuildContext context) {
    const double maxDeposit = 10000000.0;
    final minGross = 1000.0 + platformFee;
    final hasAmount = currentAmount > 0;
    final exceedsMax = hasAmount && currentAmount > maxDeposit;
    final netCredit = currentAmount - platformFee;
    final showMinError = hasAmount && !exceedsMax && netCredit < 1000;
    final fmt = NumberFormat('#,##0');
    final moneyFmt = NumberFormat.currency(
      locale: 'en_NG',
      symbol: '₦',
      decimalDigits: 2,
    );

    final subtitle = isLoadingBalance
        ? 'Available : Loading...'
        : (availableBalance != null
            ? 'Available : ${moneyFmt.format(availableBalance)}'
            : null);

    final helperText = exceedsMax
        ? 'Maximum deposit is ₦${fmt.format(maxDeposit.toInt())} per transaction'
        : (showMinError
            ? 'Minimum deposit is ₦${fmt.format(minGross.ceil())} for ₦1,000 net credit'
            : (platformFee > 0
                ? '₦${fmt.format(minGross.ceil())} minimum · ₦${fmt.format(platformFee)} fee'
                : '₦${fmt.format(minGross.ceil())} minimum · Instant Paystack credit'));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NeloAmountPanel(
          controller: controller,
          label: 'Enter amount',
          subtitle: subtitle,
          helperText: helperText,
          hasError: showMinError || exceedsMax,
        ),
        const SizedBox(height: 14),
        NeloPresetGrid(
          options: _presets.map((preset) {
            final label = '₦${fmt.format(preset)}';
            return NeloPresetOption(
              label: label,
              selected: (currentAmount - preset).abs() < 0.01,
              onTap: () {
                final formatted = fmt.format(preset);
                controller.text = formatted;
                controller.selection = TextSelection.collapsed(
                  offset: formatted.length,
                );
                onPresetSelected?.call(preset);
              },
            );
          }).toList(),
        ),
      ],
    );
  }
}
