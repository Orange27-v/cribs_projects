import 'package:cribs_arena/screens/account/widgets/pending_status_widget.dart';
import 'package:flutter/material.dart';

class BvnStatusWidget extends StatelessWidget {
  final Map<String, dynamic> responsePayload;
  final VoidCallback? onRetry;

  const BvnStatusWidget({
    super.key,
    required this.responsePayload,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final String status = responsePayload['status']?.toString() ?? 'failed';
    final String message = responsePayload['message']?.toString() ??
        'BVN verification status unknown.';

    return VerificationResultCard(
      title: 'BVN Verification',
      status: status,
      message: message,
      onRetry: onRetry,
    );
  }
}
