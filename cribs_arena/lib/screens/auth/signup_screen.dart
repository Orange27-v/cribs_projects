import 'dart:convert';
import 'dart:io';

import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/main.dart' show navigatorKey;
import 'package:cribs_arena/screens/auth/login_screen.dart';
import 'package:cribs_arena/screens/legal/privacy_policy_screen.dart';
import 'package:cribs_arena/screens/legal/terms_of_service_screen.dart';
import 'package:cribs_arena/services/firebase_messaging_service.dart';
import 'package:cribs_arena/services/user_auth_service.dart';
import 'package:cribs_arena/widgets/content_card.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flash/flash.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

import '../../constants.dart';
import '../../services/nigerian_states_service.dart';
import '../../utils/snackbar_helper.dart';
import '../../widgets/widgets.dart';
import 'email_verification_screen.dart';

/// Redesigned, non-blocking user registration screen.
/// Removes mandatory native GPS permission dialogs during signup, eliminates
/// controller leaks, adds live password rule feedback, and routes straight into
/// email verification without artificial delays.
class SignupScreen extends StatefulWidget {
  final UserAuthService? authService;

  const SignupScreen({super.key, this.authService});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _areaController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  late final UserAuthService _authService;

  String? _selectedArea;
  String? _submitError;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? UserAuthService();
    _passwordController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _areaController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<(double, double)> _readCachedCoordinatesIfPermitted() async {
    try {
      final perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.always ||
          perm == LocationPermission.whileInUse) {
        final pos = await Geolocator.getLastKnownPosition();
        if (pos != null) return (pos.latitude, pos.longitude);
      }
    } catch (_) {}
    return (0.0, 0.0);
  }

  Future<void> _handleSignup() async {
    if (_isLoading) return;
    setState(() => _submitError = null);

    if (!(_formKey.currentState?.validate() ?? false)) {
      SnackbarHelper.showError(
        context,
        kSignupFillAllFieldsError,
        position: FlashPosition.bottom,
      );
      return;
    }

    if (_selectedArea == null || _selectedArea!.trim().isEmpty) {
      SnackbarHelper.showError(
        context,
        kSelectAreaText,
        position: FlashPosition.bottom,
      );
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    try {
      final coords = await _readCachedCoordinatesIfPermitted();

      String? fcmToken;
      try {
        fcmToken = await FirebaseMessagingService(navigatorKey)
            .getStoredFCMToken()
            .timeout(const Duration(milliseconds: 250));
      } catch (_) {}

      final platform = Platform.isAndroid
          ? 'android'
          : Platform.isIOS
              ? 'ios'
              : 'unknown';

      final response = await _authService.registrationService.register(
        email: _emailController.text.trim(),
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        phone: '+234${_phoneController.text.trim()}',
        area: _selectedArea!,
        latitude: coords.$1,
        longitude: coords.$2,
        password: _passwordController.text,
        fcmToken: fcmToken,
        platform: platform,
      );

      if (!mounted) return;

      if (response.statusCode < 200 || response.statusCode >= 300) {
        String message = 'Registration failed (${response.statusCode}).';
        try {
          final body = jsonDecode(response.body) as Map<String, dynamic>;
          if (body['errors'] is Map<String, dynamic>) {
            final errors = body['errors'] as Map<String, dynamic>;
            message = errors.values
                .expand((v) => v is List ? v : [v])
                .map((e) => e.toString())
                .join('\n');
          } else {
            message = body['message']?.toString() ??
                body['error']?.toString() ??
                message;
          }
        } on FormatException {
          // Keep HTTP fallback message.
        }
        setState(() => _submitError = message);
        SnackbarHelper.showError(context, message,
            position: FlashPosition.bottom);
        return;
      }

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) =>
              EmailVerificationScreen(email: _emailController.text.trim()),
        ),
        (_) => false,
      );
    } catch (e) {
      if (!mounted) return;
      final clean = e.toString().replaceFirst('Exception: ', '').trim();
      setState(() => _submitError = clean);
      SnackbarHelper.showError(context, clean, position: FlashPosition.bottom);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = AppDimens.horizontalPadding(context);
    final pwd = _passwordController.text;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(horizontalPad, 12, horizontalPad, 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AuthTopBar(
                  buttonText: kSignInText,
                  onButtonPressed: () {
                    if (_isLoading) return;
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                    );
                  },
                ),
                const SizedBox(height: 16),
                ContentCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const AuthHeader(title: 'Create Account'),
                      Text(
                        'Quick signup — verify your email and start exploring right away.',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySmall.copyWith(height: 1.4),
                      ),
                      const SizedBox(height: 18),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final firstField = CustomTextField(
                            controller: _firstNameController,
                            labelText: kSignupFirstNameHint,
                            hintText: kSignupFirstNameHint,
                            prefixIcon: FeatherIcons.user,
                            enabled: !_isLoading,
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Required'
                                : null,
                          );
                          final lastField = CustomTextField(
                            controller: _lastNameController,
                            labelText: kSignupLastNameHint,
                            hintText: kSignupLastNameHint,
                            prefixIcon: FeatherIcons.user,
                            enabled: !_isLoading,
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Required'
                                : null,
                          );
                          if (constraints.maxWidth < 330) {
                            return Column(
                              children: [
                                firstField,
                                const SizedBox(height: 12),
                                lastField,
                              ],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(child: firstField),
                              const SizedBox(width: 10),
                              Expanded(child: lastField),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 15,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: const BorderRadius.horizontal(
                                left: Radius.circular(AppDimens.radius),
                              ),
                              border: Border.all(
                                color: AppColors.border,
                                width: AppDimens.borderWidth,
                              ),
                            ),
                            child: Text(
                              '+234',
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Expanded(
                            child: TextFormField(
                              controller: _phoneController,
                              enabled: !_isLoading,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.next,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(10),
                              ],
                              style: AppTextStyles.bodyLarge,
                              decoration: const InputDecoration(
                                labelText: kSignupPhoneNumberLabel,
                                hintText: '8012345678',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.horizontal(
                                    right: Radius.circular(AppDimens.radius),
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.horizontal(
                                    right: Radius.circular(AppDimens.radius),
                                  ),
                                  borderSide: BorderSide(
                                    color: AppColors.border,
                                    width: AppDimens.borderWidth,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.horizontal(
                                    right: Radius.circular(AppDimens.radius),
                                  ),
                                  borderSide: BorderSide(
                                    color: AppColors.primary,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                              onChanged: (value) {
                                if (value.startsWith('0')) {
                                  final trimmed = value.substring(1);
                                  _phoneController.value = TextEditingValue(
                                    text: trimmed,
                                    selection: TextSelection.collapsed(
                                      offset: trimmed.length,
                                    ),
                                  );
                                }
                              },
                              validator: (v) {
                                if (v == null || v.isEmpty) {
                                  return 'Phone number is required';
                                }
                                if (v.length != 10) {
                                  return 'Enter 10 digits without leading 0';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        controller: _areaController,
                        labelText: 'Preferred Area / State',
                        hintText: kSignupSelectAreaHint,
                        readOnly: true,
                        enabled: !_isLoading,
                        prefixIcon: FeatherIcons.mapPin,
                        suffixIcon:
                            const Icon(FeatherIcons.chevronDown, size: 18),
                        filled: _selectedArea != null,
                        fillColor: _selectedArea != null
                            ? AppColors.primaryLight.withValues(alpha: 0.45)
                            : null,
                        onTap: _isLoading
                            ? null
                            : () async {
                                final area =
                                    await _showAreaSelectionBottomSheet(
                                        context);
                                if (area != null && mounted) {
                                  setState(() {
                                    _selectedArea = area;
                                    _areaController.text = area;
                                  });
                                }
                              },
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? kSelectAreaText
                            : null,
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        controller: _emailController,
                        labelText: 'Email Address',
                        hintText: kSignupVerifiableEmailHint,
                        prefixIcon: FeatherIcons.mail,
                        enabled: !_isLoading,
                        keyboardType: TextInputType.emailAddress,
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) return 'Email is required';
                          final emailRegex = RegExp(
                              r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
                          if (!emailRegex.hasMatch(trimmed)) {
                            return 'Enter a valid email address';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      CustomPasswordField(
                        controller: _passwordController,
                        labelText: kSignupPasswordHint,
                        hintText: kSignupPasswordHint,
                        enabled: !_isLoading,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Password is required';
                          }
                          if (value.length < 8) {
                            return 'Password must be at least 8 characters';
                          }
                          if (!value.contains(RegExp(r'[A-Z]'))) {
                            return 'Include at least one uppercase letter';
                          }
                          if (!value.contains(RegExp(r'[a-z]'))) {
                            return 'Include at least one lowercase letter';
                          }
                          if (!value.contains(RegExp(r'[0-9]'))) {
                            return 'Include at least one number';
                          }
                          if (!value.contains(RegExp(r'[^A-Za-z0-9]'))) {
                            return 'Include at least one special character';
                          }
                          if (RegExp(r'(.)\1{2,}').hasMatch(value)) {
                            return 'Avoid 3+ repeating characters';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _PasswordRulePill(
                            label: '8+ chars',
                            met: pwd.length >= 8,
                          ),
                          _PasswordRulePill(
                            label: 'A-Z & a-z',
                            met: pwd.contains(RegExp(r'[A-Z]')) &&
                                pwd.contains(RegExp(r'[a-z]')),
                          ),
                          _PasswordRulePill(
                            label: '0-9',
                            met: pwd.contains(RegExp(r'[0-9]')),
                          ),
                          _PasswordRulePill(
                            label: 'Symbol',
                            met: pwd.contains(RegExp(r'[^A-Za-z0-9]')),
                          ),
                        ],
                      ),
                      if (_submitError != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.dangerLight,
                            borderRadius:
                                BorderRadius.circular(AppDimens.radius),
                          ),
                          child: Text(
                            _submitError!,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.danger,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      PrimaryButton(
                        text: _isLoading ? 'Creating Account...' : kContinueText,
                        isLoading: _isLoading,
                        onPressed: _isLoading ? null : _handleSignup,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: RichText(
                    text: TextSpan(
                      text: 'Already have an account? ',
                      style: AppTextStyles.bodyMedium,
                      children: [
                        TextSpan(
                          text: kSignInText,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                          recognizer: TapGestureRecognizer()
                            ..onTap = _isLoading
                                ? null
                                : () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const LoginScreen(),
                                      ),
                                    );
                                  },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      Text('By continuing, you agree to our ',
                          style: AppTextStyles.caption),
                      GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const TermsOfServiceScreen(),
                          ),
                        ),
                        child: Text(
                          'Terms',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(' & ', style: AppTextStyles.caption),
                      GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const PrivacyPolicyScreen(),
                          ),
                        ),
                        child: Text(
                          'Privacy Policy',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<String?> _showAreaSelectionBottomSheet(BuildContext context) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        maxChildSize: 0.9,
        minChildSize: 0.35,
        expand: false,
        builder: (context, scrollController) => _AreaSelectionBottomSheetContent(
          scrollController: scrollController,
          initialSelected: _selectedArea,
        ),
      ),
    );
  }
}

class _PasswordRulePill extends StatelessWidget {
  final String label;
  final bool met;

  const _PasswordRulePill({required this.label, required this.met});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: met ? AppColors.successLight : AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(AppDimens.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            met ? FeatherIcons.check : FeatherIcons.circle,
            size: 11,
            color: met ? AppColors.success : AppColors.textMuted,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              fontSize: 10.5,
              color: met ? AppColors.success : AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _AreaSelectionBottomSheetContent extends StatefulWidget {
  final ScrollController scrollController;
  final String? initialSelected;

  const _AreaSelectionBottomSheetContent({
    required this.scrollController,
    this.initialSelected,
  });

  @override
  State<_AreaSelectionBottomSheetContent> createState() =>
      _AreaSelectionBottomSheetContentState();
}

class _AreaSelectionBottomSheetContentState
    extends State<_AreaSelectionBottomSheetContent> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, String>> _filteredStates = [];
  String? _currentSelectedArea;

  @override
  void initState() {
    super.initState();
    _currentSelectedArea = widget.initialSelected;
    _filteredStates = NigerianStatesService.searchStates('');
    _searchController.addListener(() {
      setState(() {
        _filteredStates =
            NigerianStatesService.searchStates(_searchController.text);
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      padding: EdgeInsets.fromLTRB(
        AppDimens.horizontalPadding(context),
        12,
        AppDimens.horizontalPadding(context),
        MediaQuery.of(context).padding.bottom + 16,
      ),
      child: Column(
        children: [
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.borderMedium,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 14),
          Text(kSelectYourAreaTitle, style: AppTextStyles.h2),
          const SizedBox(height: 4),
          Text(
            kSelectAreaText,
            style: AppTextStyles.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          CustomTextField(
            controller: _searchController,
            hintText: kSearchAreaExampleHint,
            prefixIcon: FeatherIcons.search,
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.separated(
              controller: widget.scrollController,
              itemCount: _filteredStates.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 0.5, thickness: 0.5),
              itemBuilder: (context, index) {
                final state = _filteredStates[index];
                final title = state['title']!;
                final selected = _currentSelectedArea == title;
                return ListTile(
                  dense: true,
                  leading: Icon(
                    FeatherIcons.mapPin,
                    size: 16,
                    color: selected ? AppColors.primary : AppColors.textMuted,
                  ),
                  title: Text(
                    title,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  subtitle: Text(
                    state['subtitle'] ?? '',
                    style: AppTextStyles.caption,
                  ),
                  trailing: selected
                      ? const Icon(
                          FeatherIcons.checkCircle,
                          size: 18,
                          color: AppColors.primary,
                        )
                      : null,
                  onTap: () => Navigator.pop(context, title),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
