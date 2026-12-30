import 'package:cribs_arena/screens/account/widgets/pending_status_widget.dart';
import 'package:flutter/material.dart';

class VninStatusWidget extends StatelessWidget {
  final Map<String, dynamic> responsePayload;
  final VoidCallback? onRetry;

  const VninStatusWidget({
    super.key,
    required this.responsePayload,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final summaryCheck = responsePayload['summary']?['v_nin_check'];
    final String status = summaryCheck?['status']?.toString() ?? 'failed';
    final String message =
        summaryCheck?['message']?.toString() ?? 'vNIN verification failed.';

    return VerificationResultCard(
      title: 'vNIN Verification',
      status: status,
      message: message,
      onRetry: onRetry,
    );
  }
}
