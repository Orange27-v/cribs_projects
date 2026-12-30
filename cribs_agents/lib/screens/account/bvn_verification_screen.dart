import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/screens/account/nin_screens/bvn_status_screen.dart';
import 'package:cribs_agents/screens/account/widgets/verification_form_card.dart';
import 'package:cribs_agents/services/bvn_service.dart';
import 'package:cribs_agents/utils/error_handler.dart';
import 'package:cribs_agents/utils/snackbar_helper.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flash/flash.dart';
import 'package:flutter/material.dart';

class BvnVerificationScreen extends StatefulWidget {
  final BvnService? bvnService;

  const BvnVerificationScreen({super.key, this.bvnService});

  @override
  State<BvnVerificationScreen> createState() => _BvnVerificationScreenState();
}

class _BvnVerificationScreenState extends State<BvnVerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _bvnController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _dobController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  String? _gender;
  bool _isLoading = false;

  late final BvnService _bvnService;

  @override
  void initState() {
    super.initState();
    _bvnService = widget.bvnService ?? BvnService();
    _checkExistingVerification();
  }

  Future<void> _checkExistingVerification() async {
    try {
      final existingVerification =
          await _bvnService.checkExistingVerification('bvn');

      if (existingVerification['has_verification'] == true ||
          existingVerification['status'] == 'pending' ||
          existingVerification['status'] == 'verified') {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => BvnStatusScreen(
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
    _bvnController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _dobController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleBvnVerification() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final response = await _bvnService.verifyBvn(
        bvn: _bvnController.text.trim(),
        firstname: _firstNameController.text.trim(),
        lastname: _lastNameController.text.trim(),
        dob: _dobController.text.isEmpty ? null : _dobController.text,
        phone: _phoneController.text.isEmpty ? null : _phoneController.text,
        email: _emailController.text.isEmpty ? null : _emailController.text,
        gender: _gender,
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
      appBar: const AppHeaderBar(title: 'BVN Verification'),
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
                    icon: FeatherIcons.creditCard,
                    title: 'Verify Your BVN',
                    subtitle:
                        'Enter your 11-digit Bank Verification Number and personal details.',
                  ),
                  const SizedBox(height: 18),
                  CustomTextField(
                    controller: _bvnController,
                    labelText: 'BVN',
                    hintText: 'Enter your 11-digit BVN',
                    keyboardType: TextInputType.number,
                    maxLength: 11,
                    prefixIcon: FeatherIcons.creditCard,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter your BVN';
                      }
                      if (value.length != 11) {
                        return 'BVN must be 11 digits';
                      }
                      return null;
                    },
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
                  CustomTextField(
                    controller: _phoneController,
                    labelText: 'Phone Number (Optional)',
                    hintText: 'Enter your phone number',
                    keyboardType: TextInputType.phone,
                    prefixIcon: FeatherIcons.phone,
                  ),
                  const SizedBox(height: 14),
                  CustomTextField(
                    controller: _emailController,
                    labelText: 'Email Address (Optional)',
                    hintText: 'Enter your email address',
                    keyboardType: TextInputType.emailAddress,
                    prefixIcon: FeatherIcons.mail,
                  ),
                  const SizedBox(height: 14),
                  VerificationGenderDropdown(
                    value: _gender,
                    onChanged: (value) => setState(() => _gender = value),
                  ),
                  const SizedBox(height: 22),
                  PrimaryButton(
                    text: 'Verify BVN',
                    onPressed: _isLoading ? null : _handleBvnVerification,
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
