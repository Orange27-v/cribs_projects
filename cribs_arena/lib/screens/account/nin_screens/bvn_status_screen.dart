import 'package:cribs_arena/screens/account/bvn_verification_screen.dart';
import 'package:cribs_arena/screens/account/widgets/identity_verification_status_view.dart';
import 'package:cribs_arena/services/bvn_service.dart';
import 'package:flutter/material.dart';

class BvnStatusScreen extends StatefulWidget {
  final String verificationId;
  final BvnService? bvnService;
  final bool enableRealtime;

  const BvnStatusScreen({
    super.key,
    required this.verificationId,
    this.bvnService,
    this.enableRealtime = true,
  });

  @override
  State<BvnStatusScreen> createState() => _BvnStatusScreenState();
}

class _BvnStatusScreenState extends State<BvnStatusScreen> {
  late final BvnService _bvnService;
  late final bool _ownsService;

  @override
  void initState() {
    super.initState();
    _ownsService = widget.bvnService == null;
    _bvnService = widget.bvnService ?? BvnService();
  }

  @override
  Widget build(BuildContext context) {
    return IdentityVerificationStatusView(
      verificationId: widget.verificationId,
      headerTitle: 'BVN Verification Status',
      resultTitle: 'BVN Verification',
      pendingMessage: 'Checking BVN verification status...',
      enableRealtime: widget.enableRealtime,
      fetchStatus: _bvnService.getBvnStatus,
      onDisposeResources: () {
        if (_ownsService) {
          _bvnService.dispose();
        }
      },
      onRetry: () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) =>
                BvnVerificationScreen(bvnService: widget.bvnService),
          ),
        );
      },
    );
  }
}
