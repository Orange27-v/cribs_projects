import 'package:cribs_arena/screens/account/nin_screens/nin_verification_details_screen.dart';
import 'package:cribs_arena/screens/account/widgets/identity_verification_status_view.dart';
import 'package:cribs_arena/services/nin_service.dart';
import 'package:flutter/material.dart';

class NinStatusScreen extends StatefulWidget {
  final String verificationId;
  final NinService? ninService;
  final bool enableRealtime;

  const NinStatusScreen({
    super.key,
    required this.verificationId,
    this.ninService,
    this.enableRealtime = true,
  });

  @override
  State<NinStatusScreen> createState() => _NinStatusScreenState();
}

class _NinStatusScreenState extends State<NinStatusScreen> {
  late final NinService _ninService;
  late final bool _ownsService;

  @override
  void initState() {
    super.initState();
    _ownsService = widget.ninService == null;
    _ninService = widget.ninService ?? NinService();
  }

  @override
  Widget build(BuildContext context) {
    return IdentityVerificationStatusView(
      verificationId: widget.verificationId,
      headerTitle: 'NIN Verification Status',
      resultTitle: 'NIN Verification',
      pendingMessage: 'Checking NIN verification status...',
      enableRealtime: widget.enableRealtime,
      fetchStatus: _ninService.getNinStatus,
      onDisposeResources: () {
        if (_ownsService) {
          _ninService.dispose();
        }
      },
      onRetry: () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) =>
                NinVerificationDetailsScreen(ninService: widget.ninService),
          ),
        );
      },
    );
  }
}
