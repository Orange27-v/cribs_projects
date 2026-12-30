import 'package:cribs_arena/screens/account/widgets/pending_status_widget.dart';
import 'package:flutter/material.dart';

class NinStatusWidget extends StatelessWidget {
  final Map<String, dynamic> responsePayload;
  final VoidCallback? onRetry;

  const NinStatusWidget({
    super.key,
    required this.responsePayload,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final String status = responsePayload['status']?.toString() ?? 'failed';
    final String message = responsePayload['message']?.toString() ??
        'NIN verification status unknown.';

    return VerificationResultCard(
      title: 'NIN Verification',
      status: status,
      message: message,
      onRetry: onRetry,
    );
  }
}
