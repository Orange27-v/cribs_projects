import 'package:cribs_agents/widgets/currency_input_well.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Nelo-styled withdrawal amount panel + filtered 3-column preset grid & Max chip.
class WithdrawalAmountInput extends StatelessWidget {
  final TextEditingController controller;
  final double availableBalance;
  final double platformFee;
  final double currentAmount;

  static const List<double> _presets = [1000, 2000, 5000, 10000, 20000];

  const WithdrawalAmountInput({
    super.key,
    required this.controller,
    this.availableBalance = 0.0,
    this.platformFee = 0.0,
    this.currentAmount = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    const double maxWithdrawal = 10000000.0;
    final minGross = 1000.0 + platformFee;
    final hasAmount = currentAmount > 0;
    final exceedsMax = hasAmount && currentAmount > maxWithdrawal;
    final exceedsBalance = hasAmount && !exceedsMax && currentAmount > availableBalance;
    final belowMinimum =
        hasAmount && !exceedsMax && !exceedsBalance && (currentAmount - platformFee) < 1000;
    final hasError = exceedsMax || exceedsBalance || belowMinimum;

    final fmt = NumberFormat('#,##0');
    final moneyFmt = NumberFormat.currency(
      locale: 'en_NG',
      symbol: '₦',
      decimalDigits: 2,
    );

    final helperText = exceedsMax
        ? 'Maximum withdrawal is ₦${fmt.format(maxWithdrawal.toInt())} per transaction'
        : (exceedsBalance
            ? 'You only have ${moneyFmt.format(availableBalance)} available'
            : (belowMinimum
                ? 'Minimum net payout is ₦1,000 (Requires at least ₦${fmt.format(minGross.ceil())})'
                : '₦${fmt.format(minGross.ceil())} minimum · ${platformFee > 0 ? '₦${fmt.format(platformFee)} fee' : 'No fees'}'));

    final eligiblePresets =
        _presets.where((v) => v >= minGross && v <= availableBalance).toList();
    final options = <NeloPresetOption>[
      for (final preset in eligiblePresets)
        NeloPresetOption(
          label: '₦${fmt.format(preset)}',
          selected: (currentAmount - preset).abs() < 0.01,
          onTap: () => _applyValue(preset, fmt),
        ),
      if (availableBalance >= minGross)
        NeloPresetOption(
          label: 'Max',
          emphasised: true,
          selected: (currentAmount - availableBalance).abs() < 0.01,
          onTap: () => _applyValue(availableBalance, fmt),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NeloAmountPanel(
          controller: controller,
          label: 'Enter amount',
          subtitle: 'Available : ${moneyFmt.format(availableBalance)}',
          helperText: helperText,
          hasError: hasError,
        ),
        if (options.isNotEmpty) ...[
          const SizedBox(height: 14),
          NeloPresetGrid(options: options),
        ],
      ],
    );
  }

  void _applyValue(double value, NumberFormat fmt) {
    final text = value % 1 == 0
        ? fmt.format(value.toInt())
        : '${fmt.format(value.truncate())}.${value.toStringAsFixed(2).split('.')[1]}';
    controller.text = text;
    controller.selection = TextSelection.collapsed(offset: text.length);
  }
}
