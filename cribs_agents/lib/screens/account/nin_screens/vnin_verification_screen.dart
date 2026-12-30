import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/screens/account/nin_screens/vnin_status_screen.dart';
import 'package:cribs_agents/screens/account/widgets/verification_form_card.dart';
import 'package:cribs_agents/services/vnin_service.dart';
import 'package:cribs_agents/utils/error_handler.dart';
import 'package:cribs_agents/utils/snackbar_helper.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flash/flash.dart';
import 'package:flutter/material.dart';

class VninVerificationScreen extends StatefulWidget {
  final VninService? vninService;

  const VninVerificationScreen({super.key, this.vninService});

  @override
  State<VninVerificationScreen> createState() => _VninVerificationScreenState();
}

class _VninVerificationScreenState extends State<VninVerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _vninController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _dobController = TextEditingController();
  String? _gender;
  bool _isLoading = false;

  late final VninService _vninService;

  @override
  void initState() {
    super.initState();
    _vninService = widget.vninService ?? VninService();
    _checkExistingVerification();
  }

  Future<void> _checkExistingVerification() async {
    try {
      final existingVerification =
          await _vninService.checkExistingVerification('vnin');

      if (existingVerification['has_verification'] == true) {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => VninStatusScreen(
                verificationId: existingVerification['verification_id'],
              ),
            ),
          );
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _vninController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _dobController.dispose();
    super.dispose();
  }

  Future<void> _handleVninVerification() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final response = await _vninService.verifyVnin(
        vnin: _vninController.text.trim(),
        firstname: _firstNameController.text.trim(),
        lastname: _lastNameController.text.trim(),
        dob: _dobController.text.isEmpty ? null : _dobController.text,
        gender: _gender,
      );

      if (!mounted) return;
      SnackbarHelper.showSuccess(
        context,
        response['message'] ?? 'vNIN verification initiated.',
        position: FlashPosition.bottom,
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) =>
              VninStatusScreen(verificationId: response['verification_id']),
        ),
      );
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(
          context,
          ErrorHandler.getErrorMessage(e),
          position: FlashPosition.bottom,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hPad = AppDimens.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppHeaderBar(title: 'vNIN Verification'),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 24),
          child: CardContainer(
            padding: const EdgeInsets.all(16),
            borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const VerificationIntroHeader(
                    icon: FeatherIcons.shield,
                    title: 'Verify Your vNIN',
                    subtitle:
                        'Enter your Virtual NIN and personal details to verify your identity.',
                  ),
                  const SizedBox(height: 18),
                  CustomTextField(
                    controller: _vninController,
                    labelText: 'Virtual NIN',
                    hintText: 'Enter your vNIN',
                    prefixIcon: FeatherIcons.creditCard,
                    validator: (value) => (value == null || value.trim().isEmpty)
                        ? 'Please enter your vNIN'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  CustomTextField(
                    controller: _firstNameController,
                    labelText: 'First Name',
                    hintText: 'Enter your first name',
                    prefixIcon: FeatherIcons.user,
                    validator: (value) => (value == null || value.trim().isEmpty)
                        ? 'Please enter your first name'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  CustomTextField(
                    controller: _lastNameController,
                    labelText: 'Last Name',
                    hintText: 'Enter your last name',
                    prefixIcon: FeatherIcons.user,
                    validator: (value) => (value == null || value.trim().isEmpty)
                        ? 'Please enter your last name'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  CustomDatePicker(
                    controller: _dobController,
                    hintText: 'Date of Birth (YYYY-MM-DD)',
                  ),
                  const SizedBox(height: 14),
                  VerificationGenderDropdown(
                    value: _gender,
                    onChanged: (value) => setState(() => _gender = value),
                  ),
                  const SizedBox(height: 22),
                  PrimaryButton(
                    text: 'Verify vNIN',
                    onPressed: _isLoading ? null : _handleVninVerification,
                    isLoading: _isLoading,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
