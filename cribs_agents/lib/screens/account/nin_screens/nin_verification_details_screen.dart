import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/screens/account/nin_screens/nin_status_screen.dart';
import 'package:cribs_agents/screens/account/widgets/verification_form_card.dart';
import 'package:cribs_agents/services/nin_service.dart';
import 'package:cribs_agents/utils/error_handler.dart';
import 'package:cribs_agents/utils/snackbar_helper.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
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
  final _formKey = GlobalKey<FormState>();
  final _ninController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _dobController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  String? _gender;
  bool _isLoading = false;

  late final NinService _ninService;

  @override
  void initState() {
    super.initState();
    _ninService = widget.ninService ?? NinService();
    _checkExistingVerification();
  }

  Future<void> _checkExistingVerification() async {
    try {
      final existingVerification =
          await _ninService.checkExistingVerification('nin');

      if (existingVerification['has_verification'] == true ||
          existingVerification['status'] == 'pending' ||
          existingVerification['status'] == 'verified') {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => NinStatusScreen(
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
    _ninController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _dobController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleNinVerification() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final response = await _ninService.verifyNin(
        nin: _ninController.text.trim(),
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
        response['message'] ?? 'NIN verification initiated.',
        position: FlashPosition.bottom,
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) =>
              NinStatusScreen(verificationId: response['verification_id']),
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
      appBar: const AppHeaderBar(title: 'NIN Verification'),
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
                    title: 'Verify Your NIN',
                    subtitle:
                        'Enter your 11-digit National Identification Number and personal details.',
                  ),
                  const SizedBox(height: 18),
                  CustomTextField(
                    controller: _ninController,
                    labelText: 'NIN',
                    hintText: 'Enter your 11-digit NIN',
                    keyboardType: TextInputType.number,
                    maxLength: 11,
                    prefixIcon: FeatherIcons.creditCard,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter your NIN';
                      }
                      if (value.length != 11) {
                        return 'NIN must be 11 digits';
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
                    text: 'Verify NIN',
                    onPressed: _isLoading ? null : _handleNinVerification,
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
