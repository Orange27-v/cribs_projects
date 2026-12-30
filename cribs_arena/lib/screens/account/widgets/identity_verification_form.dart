import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/provider/user_provider.dart';
import 'package:cribs_arena/widgets/content_card.dart';
import 'package:cribs_arena/widgets/settings_kit.dart';
import 'package:cribs_arena/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

enum IdentityVerificationKind { nin, bvn }

class IdentityVerificationPayload {
  final String idNumber;
  final String firstName;
  final String lastName;
  final String? dob;
  final String? phone;
  final String? email;
  final String? gender;

  const IdentityVerificationPayload({
    required this.idNumber,
    required this.firstName,
    required this.lastName,
    this.dob,
    this.phone,
    this.email,
    this.gender,
  });
}

/// Shared clean identity verification form used for both NIN and BVN flows.
/// Pre-fills known profile details and keeps optional matching fields collapsed
/// behind progressive disclosure for faster, uncluttered onboarding.
class IdentityVerificationForm extends StatefulWidget {
  final IdentityVerificationKind kind;
  final bool isSubmitting;
  final Future<void> Function(IdentityVerificationPayload payload) onSubmit;

  const IdentityVerificationForm({
    super.key,
    required this.kind,
    required this.isSubmitting,
    required this.onSubmit,
  });

  @override
  State<IdentityVerificationForm> createState() =>
      _IdentityVerificationFormState();
}

class _IdentityVerificationFormState extends State<IdentityVerificationForm> {
  final _formKey = GlobalKey<FormState>();
  final _idController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _dobController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();

  String? _gender;
  bool _showOptional = false;
  bool _prefilled = false;

  bool get _isNin => widget.kind == IdentityVerificationKind.nin;
  String get _codeLabel => _isNin ? 'NIN' : 'BVN';
  String get _fullLabel => _isNin
      ? 'National Identification Number (NIN)'
      : 'Bank Verification Number (BVN)';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_prefilled) return;
    _prefilled = true;
    final user = Provider.of<UserProvider>(context, listen: false).user;
    if (user == null) return;

    _firstNameController.text = user['first_name']?.toString() ?? '';
    _lastNameController.text = user['last_name']?.toString() ?? '';
    _phoneController.text = user['phone']?.toString() ?? '';
    _emailController.text = user['email']?.toString() ?? '';
  }

  @override
  void dispose() {
    _idController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _dobController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 25, 1, 1),
      firstDate: DateTime(1920),
      lastDate: DateTime(now.year - 16, 12, 31),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (picked != null && mounted) {
      setState(() {
        _dobController.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  void _handleSubmit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    widget.onSubmit(
      IdentityVerificationPayload(
        idNumber: _idController.text.trim(),
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        dob: _dobController.text.trim().isEmpty
            ? null
            : _dobController.text.trim(),
        phone: _phoneController.text.trim().isEmpty
            ? null
            : _phoneController.text.trim(),
        email: _emailController.text.trim().isEmpty
            ? null
            : _emailController.text.trim(),
        gender: _gender,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final digitCount = _idController.text.trim().length;

    return Form(
      key: _formKey,
      child: ListView(
        padding: AppDimens.screenInsets,
        children: [
          ContentCard(
            backgroundColor: AppColors.primaryLight,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  FeatherIcons.lock,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Enter your 11-digit $_fullLabel and legal name as registered. Your details are encrypted and never shown to agents.',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.primaryDark,
                      height: 1.45,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SettingsGroup(
            label: 'Required Identity Details',
            padding: const EdgeInsets.all(16),
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '11-Digit $_codeLabel',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        '$digitCount / 11',
                        style: AppTextStyles.caption.copyWith(
                          color: digitCount == 11
                              ? AppColors.success
                              : AppColors.textMuted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _idController,
                    keyboardType: TextInputType.number,
                    maxLength: 11,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (_) => setState(() {}),
                    style: AppTextStyles.bodyLarge.copyWith(
                      letterSpacing: 1.1,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: 'e.g. 12345678901',
                      prefixIcon: Icon(
                        _isNin ? FeatherIcons.shield : FeatherIcons.creditCard,
                        size: 18,
                      ),
                    ),
                    validator: (value) {
                      final trimmed = value?.trim() ?? '';
                      if (trimmed.isEmpty) {
                        return 'Please enter your $_codeLabel';
                      }
                      if (trimmed.length != 11) {
                        return '$_codeLabel must be exactly 11 digits';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: CustomTextField(
                          controller: _firstNameController,
                          labelText: 'First Name',
                          hintText: 'First name',
                          prefixIcon: FeatherIcons.user,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Required'
                              : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: CustomTextField(
                          controller: _lastNameController,
                          labelText: 'Last Name',
                          hintText: 'Last name',
                          prefixIcon: FeatherIcons.user,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Required'
                              : null,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          SettingsGroup(
            children: [
              Material(
                color: AppColors.surface,
                child: InkWell(
                  onTap: () => setState(() => _showOptional = !_showOptional),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    child: Row(
                      children: [
                        const IconTile(
                          icon: FeatherIcons.sliders,
                          tone: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Optional Matching Details',
                                style: AppTextStyles.bodyLarge.copyWith(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                'Date of birth, phone, email, or gender',
                                style: AppTextStyles.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          _showOptional
                              ? FeatherIcons.chevronUp
                              : FeatherIcons.chevronDown,
                          size: 18,
                          color: AppColors.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (_showOptional)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  child: Column(
                    children: [
                      const SizedBox(height: 8),
                      CustomTextField(
                        controller: _dobController,
                        labelText: 'Date of Birth (Optional)',
                        hintText: 'YYYY-MM-DD',
                        readOnly: true,
                        onTap: _pickDob,
                        prefixIcon: FeatherIcons.calendar,
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        controller: _phoneController,
                        labelText: 'Phone Number (Optional)',
                        hintText: 'Enter phone number',
                        keyboardType: TextInputType.phone,
                        prefixIcon: FeatherIcons.phone,
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        controller: _emailController,
                        labelText: 'Email Address (Optional)',
                        hintText: 'Enter email address',
                        keyboardType: TextInputType.emailAddress,
                        prefixIcon: FeatherIcons.mail,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _gender,
                        isExpanded: true,
                        hint: const Text(
                          'Gender (Optional)',
                          overflow: TextOverflow.ellipsis,
                        ),
                        items: const ['Male', 'Female']
                            .map((g) => DropdownMenuItem(
                                  value: g,
                                  child: Text(g, overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        onChanged: (v) => setState(() => _gender = v),
                        decoration: const InputDecoration(
                          prefixIcon: Icon(FeatherIcons.users, size: 18),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            text: 'Verify $_codeLabel',
            icon: const Icon(
              FeatherIcons.checkCircle,
              size: 17,
              color: AppColors.textInverse,
            ),
            isLoading: widget.isSubmitting,
            onPressed: widget.isSubmitting ? null : _handleSubmit,
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
