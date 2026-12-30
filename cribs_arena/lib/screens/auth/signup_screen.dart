import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/screens/auth/login_screen.dart';
import 'package:cribs_arena/screens/legal/privacy_policy_screen.dart';
import 'package:cribs_arena/screens/legal/terms_of_service_screen.dart';
import 'package:cribs_arena/services/google_auth_service.dart';
import 'package:cribs_arena/services/user_auth_service.dart';
import 'package:cribs_arena/services/user_login_service.dart';
import 'package:cribs_arena/utils/snackbar_helper.dart';
import 'package:cribs_arena/widgets/content_card.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flash/flash.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../constants.dart';
import '../../widgets/widgets.dart';
import 'google_auth_helper.dart';

/// Google-only new account creation screen.
/// Eliminates manual username, password, and email OTP entry — authenticates
/// via Google Cloud OAuth 2.0 and proceeds to [CompleteProfileTermsScreen]
/// for manual phone, address/area, and terms consent when new.
class SignupScreen extends StatefulWidget {
  final UserAuthService? authService;
  final GoogleAuthService? googleAuthService;
  final VoidCallback? onAuthenticated;

  const SignupScreen({
    super.key,
    this.authService,
    this.googleAuthService,
    this.onAuthenticated,
  });

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  late final UserAuthService _authService;
  late final GoogleAuthService _googleAuthService;
  bool _isLoading = false;
  String? _authError;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? UserAuthService();
    _googleAuthService = widget.googleAuthService ?? GoogleAuthService();
  }

  Future<void> _handleGoogleSignup() async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
      _authError = null;
    });

    try {
      await GoogleAuthFlowHelper.signInWithGoogle(
        context,
        authService: _authService,
        googleAuthService: _googleAuthService,
        onAuthenticated: widget.onAuthenticated,
      );
    } on LoginAuthException catch (e) {
      if (!mounted) return;
      setState(() => _authError = e.message);
      SnackbarHelper.showError(context, e.message, position: FlashPosition.bottom);
    } catch (e) {
      if (!mounted) return;
      final clean = e.toString().replaceFirst('Exception: ', '').trim();
      setState(() => _authError = clean);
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

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(horizontalPad, 12, horizontalPad, 24),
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
              const SizedBox(height: 18),
              ContentCard(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AuthHeader(title: 'Create Account'),
                    Text(
                      'Join Cribs Arena instantly with your Google account—no password or email code required.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodySmall.copyWith(height: 1.45),
                    ),
                    const SizedBox(height: 18),
                    const Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _FeatureBadge(
                          icon: FeatherIcons.checkCircle,
                          label: 'Verified instantly',
                        ),
                        _FeatureBadge(
                          icon: FeatherIcons.mapPin,
                          label: '1-step setup',
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    if (_authError != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.dangerLight,
                          borderRadius:
                              BorderRadius.circular(AppDimens.radius),
                          border: Border.all(
                            color: AppColors.danger.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              FeatherIcons.alertCircle,
                              size: 16,
                              color: AppColors.danger,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _authError!,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.danger,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    GoogleSignInButton(
                      isLoading: _isLoading,
                      onPressed: _handleGoogleSignup,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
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
              const SizedBox(height: 10),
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
    );
  }
}

class _FeatureBadge extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FeatureBadge({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primaryLight.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(AppDimens.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.primaryDark),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
