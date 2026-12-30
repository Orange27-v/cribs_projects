import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/main.dart' show navigatorKey;
import 'package:cribs_arena/provider/user_provider.dart';
import 'package:cribs_arena/screens/main_layout.dart';
import 'package:cribs_arena/services/firebase_messaging_service.dart';
import 'package:cribs_arena/services/google_auth_service.dart';
import 'package:cribs_arena/services/user_auth_service.dart';
import 'package:cribs_arena/services/user_login_service.dart';
import 'package:cribs_arena/widgets/content_card.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../constants.dart';
import '../../widgets/widgets.dart';
import 'email_verification_screen.dart';
import 'forgot_password_screen.dart';
import 'google_auth_helper.dart';
import 'signup_screen.dart';

/// Redesigned, low-latency login flow with inline credential / password error
/// feedback, direct user payload hydration (skipping redundant Splash/profile waits),
/// and immediate navigation to [MainLayout] or [EmailVerificationScreen].
class LoginScreen extends StatefulWidget {
  final UserAuthService? authService;
  final GoogleAuthService? googleAuthService;
  final String? initialEmail;
  final VoidCallback? onAuthenticated;

  const LoginScreen({
    super.key,
    this.authService,
    this.googleAuthService,
    this.initialEmail,
    this.onAuthenticated,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const String _cachedUserKey = 'cached_user_profile';

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  final TextEditingController _passwordController = TextEditingController();
  late final UserAuthService _authService;
  late final GoogleAuthService _googleAuthService;

  bool _isLoggingIn = false;
  bool _isGoogleSigningIn = false;
  String? _authError;
  bool _showResetPasswordShortcut = false;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail ?? '');
    _authService = widget.authService ?? UserAuthService();
    _googleAuthService = widget.googleAuthService ?? GoogleAuthService();
    _passwordController.addListener(_clearAuthError);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _clearAuthError() {
    if (_authError != null || _showResetPasswordShortcut) {
      setState(() {
        _authError = null;
        _showResetPasswordShortcut = false;
      });
    }
  }

  Future<void> _handleSignIn() async {
    if (_isLoggingIn) return;
    _clearAuthError();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoggingIn = true);

    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;

      // Read locally cached FCM token synchronously/fast so login never stalls.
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

      final loginResponse = await _authService.loginService.login(
        email: email,
        password: password,
        fcmToken: fcmToken,
        platform: platform,
      );

      if (!mounted) return;

      if (loginResponse.statusCode >= 200 && loginResponse.statusCode < 300) {
        final decoded = jsonDecode(loginResponse.body) as Map<String, dynamic>;
        Map<String, dynamic>? userMap;
        if (decoded['user'] is Map<String, dynamic>) {
          userMap = decoded['user'] as Map<String, dynamic>;
        } else {
          final fetched = await _authService.fetchUserData();
          if (fetched['data'] is Map<String, dynamic>) {
            userMap = fetched['data'] as Map<String, dynamic>;
          }
        }

        if (!mounted) return;
        if (userMap != null) {
          Provider.of<UserProvider>(context, listen: false).setUser(userMap);
          unawaited(
            SharedPreferences.getInstance().then((prefs) async {
              await prefs.setBool('onboarded_user', true);
              await prefs.setString(_cachedUserKey, jsonEncode(userMap));
            }).catchError((_) {}),
          );
        }

        // Sync FCM token in background without blocking home entry.
        unawaited(
          FirebaseMessagingService(navigatorKey)
              .sendTokenToServer()
              .catchError((_) {}),
        );

        if (widget.onAuthenticated != null) {
          widget.onAuthenticated!();
        } else {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const MainLayout()),
            (_) => false,
          );
        }
        return;
      }

      if (loginResponse.statusCode == 403) {
        final responseBody =
            jsonDecode(loginResponse.body) as Map<String, dynamic>;
        if (responseBody['requires_verification'] == true) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => EmailVerificationScreen(
                email: responseBody['email']?.toString() ?? email,
              ),
            ),
          );
          return;
        }
        setState(() {
          _authError =
              responseBody['error']?.toString() ?? 'Access denied. Try again.';
        });
      }
    } on LoginAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _authError = e.message;
        _showResetPasswordShortcut = e.isIncorrectPassword ||
            e.message.toLowerCase().contains('password');
      });
    } catch (e) {
      if (!mounted) return;
      final clean = e.toString().replaceFirst('Exception: ', '').trim();
      setState(() {
        _authError = clean;
        _showResetPasswordShortcut =
            clean.toLowerCase().contains('password');
      });
    } finally {
      if (mounted) {
        setState(() => _isLoggingIn = false);
      }
    }
  }

  Future<void> _handleGoogleSignIn() async {
    if (_isLoggingIn || _isGoogleSigningIn) return;
    _clearAuthError();
    FocusScope.of(context).unfocus();
    setState(() => _isGoogleSigningIn = true);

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
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _authError = e.toString().replaceFirst('Exception: ', '').trim();
      });
    } finally {
      if (mounted) {
        setState(() => _isGoogleSigningIn = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = AppDimens.horizontalPadding(context);
    final isBusy = _isLoggingIn || _isGoogleSigningIn;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(horizontalPad, 12, horizontalPad, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AuthTopBar(
                  buttonText: kSignUpText,
                  onButtonPressed: () {
                    if (isBusy) return;
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SignupScreen()),
                    );
                  },
                ),
                const SizedBox(height: 18),
                ContentCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const AuthHeader(title: 'Welcome Back'),
                      Text(
                        'Continue with Google or sign in with your existing email.',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySmall.copyWith(height: 1.45),
                      ),
                      const SizedBox(height: 18),
                      GoogleSignInButton(
                        isLoading: _isGoogleSigningIn,
                        onPressed: isBusy ? null : _handleGoogleSignIn,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Expanded(child: Divider()),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              'or sign in with email',
                              style: AppTextStyles.caption,
                            ),
                          ),
                          const Expanded(child: Divider()),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _emailController,
                        enabled: !isBusy,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        onChanged: (_) => _clearAuthError(),
                        style: AppTextStyles.bodyLarge,
                        decoration: const InputDecoration(
                          labelText: 'Email Address',
                          hintText: 'you@example.com',
                          prefixIcon: Icon(FeatherIcons.mail, size: 18),
                        ),
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) {
                            return 'Please enter your email address';
                          }
                          if (!trimmed.contains('@')) {
                            return 'Enter a valid email address';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      CustomPasswordField(
                        controller: _passwordController,
                        labelText: kLoginPasswordHint,
                        hintText: kLoginPasswordHint,
                        enabled: !isBusy,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter your password';
                          }
                          if (value.length < 6) {
                            return 'Password must be at least 6 characters';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _isLoggingIn
                              ? null
                              : () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const ForgotPasswordScreen(),
                                    ),
                                  );
                                },
                          child: Text(
                            'Forgot Password?',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      if (_authError != null) ...[
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.dangerLight,
                            borderRadius:
                                BorderRadius.circular(AppDimens.radius),
                            border: Border.all(
                              color: AppColors.danger.withValues(alpha: 0.35),
                              width: AppDimens.borderWidth,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                FeatherIcons.alertCircle,
                                size: 17,
                                color: AppColors.danger,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _authError!,
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: AppColors.danger,
                                        fontWeight: FontWeight.w600,
                                        height: 1.35,
                                      ),
                                    ),
                                    if (_showResetPasswordShortcut) ...[
                                      const SizedBox(height: 6),
                                      GestureDetector(
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  const ForgotPasswordScreen(),
                                            ),
                                          );
                                        },
                                        child: Text(
                                          'Reset password instead →',
                                          style:
                                              AppTextStyles.caption.copyWith(
                                            color: AppColors.primaryDark,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ] else
                        const SizedBox(height: 10),
                      PrimaryButton(
                        text: _isLoggingIn ? 'Signing in...' : kSignInText,
                        isLoading: _isLoggingIn,
                        onPressed: isBusy ? null : _handleSignIn,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Center(
                  child: RichText(
                    text: TextSpan(
                      text: "Don't have an account? ",
                      style: AppTextStyles.bodyMedium,
                      children: [
                        TextSpan(
                          text: kSignUpText,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                          recognizer: TapGestureRecognizer()
                            ..onTap = isBusy
                                ? null
                                : () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const SignupScreen(),
                                      ),
                                    );
                                  },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
