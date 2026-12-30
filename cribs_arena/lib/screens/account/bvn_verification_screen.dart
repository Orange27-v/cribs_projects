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
  const BvnVerificationScreen({super.key});

  @override
  State<BvnVerificationScreen> createState() => _BvnVerificationScreenState();
}

class _BvnVerificationScreenState extends State<BvnVerificationScreen> {
  final BvnService _bvnService = BvnService();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _checkExistingVerification();
  }

  Future<void> _checkExistingVerification() async {
    try {
      final existing = await _bvnService.checkExistingVerification('bvn');
      if (!mounted) return;
      if (existing['has_verification'] == true ||
          existing['status'] == 'pending' ||
          existing['status'] == 'verified') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => BvnStatusScreen(
              verificationId: existing['verification_id'],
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
      SnackbarHelper.showSuccess(
        context,
        response['message'] ?? 'BVN verification initiated.',
        position: FlashPosition.bottom,
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) =>
              BvnStatusScreen(verificationId: response['verification_id']),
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
