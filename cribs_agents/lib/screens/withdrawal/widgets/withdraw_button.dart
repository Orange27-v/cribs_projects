import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../widgets/widgets.dart';

class WithdrawButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool isWithdrawing;
  final double amount;

  const WithdrawButton({
    super.key,
    required this.onPressed,
    required this.isWithdrawing,
    this.amount = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    final label = amount > 0
        ? 'Withdraw ₦${NumberFormat('#,##0').format(amount)}'
        : 'Withdraw Funds';
    return PrimaryButton(
      text: label,
      onPressed: onPressed,
      isLoading: isWithdrawing,
    );
  }
}
