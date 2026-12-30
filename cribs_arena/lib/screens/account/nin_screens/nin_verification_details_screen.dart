import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/screens/account/nin_screens/nin_status_screen.dart';
import 'package:cribs_arena/screens/account/widgets/identity_verification_form.dart';
import 'package:cribs_arena/services/nin_service.dart';
import 'package:cribs_arena/utils/error_handler.dart';
import 'package:cribs_arena/utils/snackbar_helper.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:flash/flash.dart';
import 'package:flutter/material.dart';

class NinVerificationDetailsScreen extends StatefulWidget {
  final NinService? ninService;

  const NinVerificationDetailsScreen({super.key, this.ninService});

  @override
  State<NinVerificationDetailsScreen> createState() =>
      _NinVerificationDetailsScreenState();
}

class _NinVerificationDetailsScreenState
    extends State<NinVerificationDetailsScreen> {
  late final NinService _ninService;
  late final bool _ownsService;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _ownsService = widget.ninService == null;
    _ninService = widget.ninService ?? NinService();
    _checkExistingVerification();
  }

  @override
  void dispose() {
    if (_ownsService) {
      _ninService.dispose();
    }
    super.dispose();
  }

  Future<void> _checkExistingVerification() async {
    try {
      final existing = await _ninService.checkExistingVerification('nin');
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
            builder: (_) => NinStatusScreen(
              verificationId: existingId,
              ninService: widget.ninService,
            ),
          ),
        );
      }
    } catch (_) {
      // Keep the verification form visible when check fails.
    }
  }

  Future<void> _handleNinVerification(
    IdentityVerificationPayload payload,
  ) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      final response = await _ninService.verifyNin(
        nin: payload.idNumber,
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
        response['message'] ?? 'NIN verification initiated.',
        position: FlashPosition.bottom,
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => NinStatusScreen(
            verificationId: verificationId,
            ninService: widget.ninService,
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
          const AppHeaderBar(title: 'NIN Verification'),
          Expanded(
            child: IdentityVerificationForm(
              kind: IdentityVerificationKind.nin,
              isSubmitting: _isLoading,
              onSubmit: _handleNinVerification,
            ),
          ),
        ],
      ),
    );
  }
}
