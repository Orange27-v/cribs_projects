import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/main.dart' show navigatorKey;
import 'package:cribs_agents/provider/agent_provider.dart';
import 'package:cribs_agents/screens/auth/complete_agent_profile_terms_screen.dart';
import 'package:cribs_agents/screens/auth/google_auth_helper.dart';
import 'package:cribs_agents/screens/main_layout.dart';
import 'package:cribs_agents/services/auth_service.dart';
import 'package:cribs_agents/services/firebase_messaging_service.dart';
import 'package:cribs_agents/services/google_auth_service.dart';
import 'package:cribs_agents/widgets/content_card.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../constants.dart';
import '../../widgets/widgets.dart';
import 'email_verification_screen.dart';
import 'forgot_password_screen.dart';
import 'signup_screen.dart';

/// Exact Cribs Arena LoginScreen UI adapted for Cribs Agents:
/// AuthTopBar + ContentCard + AuthHeader + white GoogleSignInButton +
/// email/password login with inline credential errors and Reset Password shortcut.
class LoginScreen extends StatefulWidget {
  final AuthService? authService;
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
  static const String _cachedAgentKey = 'cached_agent_profile';

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  final TextEditingController _passwordController = TextEditingController();
  late final AuthService _authService;
  late final GoogleAuthService _googleAuthService;

  bool _isLoggingIn = false;
  bool _isGoogleSigningIn = false;
  String? _authError;
  bool _showResetPasswordShortcut = false;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail ?? '');
    _authService = widget.authService ?? AuthService();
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
    if (_isLoggingIn || _isGoogleSigningIn) return;
    _clearAuthError();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoggingIn = true);

    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;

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

      final loginResponse = await _authService.login(
        email: email,
        password: password,
        fcmToken: fcmToken,
        platform: platform,
      );

      if (!mounted) return;

      final body = jsonDecode(loginResponse.body) as Map<String, dynamic>;
      if (loginResponse.statusCode >= 200 && loginResponse.statusCode < 300) {
        Map<String, dynamic>? agentMap;
        if (body['user'] is Map<String, dynamic>) {
          agentMap = Map<String, dynamic>.from(body['user'] as Map);
        } else {
          final fetched = await _authService.fetchUserData();
          if (fetched['data'] is Map<String, dynamic>) {
            agentMap = Map<String, dynamic>.from(fetched['data'] as Map);
          }
        }

        if (!mounted) return;

        final needsOnboarding = AuthService.needsProfileOnboarding(agentMap);
        if (agentMap != null) {
          agentMap['needs_onboarding'] = needsOnboarding;
          context.read<AgentProvider>().setAgent(Agent.fromJson(agentMap));
          unawaited(
            SharedPreferences.getInstance().then((prefs) async {
              await prefs.setBool('onboarded_agent', !needsOnboarding);
              await prefs.setString(_cachedAgentKey, jsonEncode(agentMap));
            }).catchError((_) {}),
          );
        }

        unawaited(
          FirebaseMessagingService(navigatorKey)
              .sendTokenToServer()
              .catchError((_) {}),
        );

        if (needsOnboarding && widget.onAuthenticated == null) {
          final fullName = agentMap != null
              ? '${agentMap['first_name'] ?? ''} ${agentMap['last_name'] ?? ''}'
                  .trim()
              : null;
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
              builder: (_) => CompleteAgentProfileTermsScreen(
                authService: _authService,
                initialEmail: agentMap?['email']?.toString(),
                initialName: fullName,
              ),
            ),
            (_) => false,
          );
          return;
        }

        if (widget.onAuthenticated != null) {
          widget.onAuthenticated!();
        } else {
          final lat =
              double.tryParse(agentMap?['latitude']?.toString() ?? '0') ?? 0.0;
          final lng =
              double.tryParse(agentMap?['longitude']?.toString() ?? '0') ?? 0.0;
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
              builder: (_) => MainLayout(
                userLatitude: lat,
                userLongitude: lng,
              ),
            ),
            (_) => false,
          );
        }
        return;
      }

      if (loginResponse.statusCode == 403 &&
          body['requires_verification'] == true) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => EmailVerificationScreen(
              email: body['email']?.toString() ?? email,
            ),
          ),
        );
        return;
      }

      final errorCode = body['error_code']?.toString();
      String message =
          body['message']?.toString() ?? 'Access denied. Please try again.';
      if (errorCode == 'account_not_found') {
        message =
            'No account found with this email address. Tap Continue with Google or sign up.';
      } else if (errorCode == 'use_google_signin') {
        message =
            'This account uses Google Sign-In. Tap Continue with Google above.';
      }

      setState(() {
        _authError = message;
        _showResetPasswordShortcut = errorCode == 'incorrect_password' ||
            message.toLowerCase().contains('password');
      });
    } on AgentAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _authError = e.message;
        _showResetPasswordShortcut = e.errorCode == 'incorrect_password' ||
            e.message.toLowerCase().contains('password');
      });
    } catch (e) {
      if (!mounted) return;
      final clean = e.toString().replaceFirst('Exception: ', '').trim();
      setState(() {
        _authError = clean;
        _showResetPasswordShortcut = clean.toLowerCase().contains('password');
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
    } on AgentAuthException catch (e) {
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
                          Flexible(
                            flex: 6,
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              child: Text(
                                'or sign in with email',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.caption,
                              ),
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
                          onPressed: isBusy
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
