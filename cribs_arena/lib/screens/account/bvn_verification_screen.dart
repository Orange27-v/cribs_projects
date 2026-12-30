import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/screens/account/nin_screens/bvn_status_screen.dart';
import 'package:cribs_arena/screens/account/widgets/identity_verification_form.dart';
import 'package:cribs_arena/services/bvn_service.dart';
import 'package:cribs_arena/utils/error_handler.dart';
import 'package:cribs_arena/utils/snackbar_helper.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:flash/flash.dart';
import 'package:flutter/material.dart';

class BvnVerificationScreen extends StatefulWidget {
  final BvnService? bvnService;

  const BvnVerificationScreen({super.key, this.bvnService});

  @override
  State<BvnVerificationScreen> createState() => _BvnVerificationScreenState();
}

class _BvnVerificationScreenState extends State<BvnVerificationScreen> {
  late final BvnService _bvnService;
  late final bool _ownsService;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _ownsService = widget.bvnService == null;
    _bvnService = widget.bvnService ?? BvnService();
    _checkExistingVerification();
  }

  @override
  void dispose() {
    if (_ownsService) {
      _bvnService.dispose();
    }
    super.dispose();
  }

  Future<void> _checkExistingVerification() async {
    try {
      final existing = await _bvnService.checkExistingVerification('bvn');
      if (!mounted) return;
      final existingId = existing['verification_id']?.toString() ?? '';
      final status = existing['status']?.toString() ?? '';
      if (existingId.isNotEmpty &&
          (existing['has_verification'] == true ||
              status == 'pending' ||
              status == 'verified')) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => BvnStatusScreen(
              verificationId: existingId,
              bvnService: widget.bvnService,
            ),
          ),
        );
      }
    } catch (_) {
      // Keep the verification form visible when check fails.
    }
  }

  Future<void> _handleBvnVerification(
    IdentityVerificationPayload payload,
  ) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      final response = await _bvnService.verifyBvn(
        bvn: payload.idNumber,
        firstname: payload.firstName,
        lastname: payload.lastName,
        dob: payload.dob,
        phone: payload.phone,
        email: payload.email,
        gender: payload.gender,
      );

      if (!mounted) return;
      final verificationId = response['verification_id']?.toString() ?? '';
      if (verificationId.isEmpty) {
        throw Exception('Invalid verification reference returned.');
      }

      SnackbarHelper.showSuccess(
        context,
        response['message'] ?? 'BVN verification initiated.',
        position: FlashPosition.bottom,
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => BvnStatusScreen(
            verificationId: verificationId,
            bvnService: widget.bvnService,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      SnackbarHelper.showError(
        context,
        ErrorHandler.getErrorMessage(e),
        position: FlashPosition.bottom,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppHeaderBar(title: 'BVN Verification'),
          Expanded(
            child: IdentityVerificationForm(
              kind: IdentityVerificationKind.bvn,
              isSubmitting: _isLoading,
              onSubmit: _handleBvnVerification,
            ),
          ),
        ],
      ),
    );
  }
}
