import 'dart:async';
import 'dart:convert';

import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/provider/user_provider.dart';
import 'package:cribs_arena/screens/auth/signup_screen.dart';
import 'package:cribs_arena/screens/main_layout.dart';
import 'package:cribs_arena/services/auth_service.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/content_card.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/email_verification_service.dart';
import '../../widgets/widgets.dart';
import 'login_screen.dart';

/// Fast email OTP verification screen supporting paste, immediate 4-digit
/// auto-submission, inline error display, and zero-delay auto-login into
/// [MainLayout] when the backend returns a session token.
class EmailVerificationScreen extends StatefulWidget {
  final String email;
  final EmailVerificationService? verificationService;
  final AuthService? authService;
  final VoidCallback? onAuthenticated;

  const EmailVerificationScreen({
    super.key,
    required this.email,
    this.verificationService,
    this.authService,
    this.onAuthenticated,
  });

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  static const String _cachedUserKey = 'cached_user_profile';

  final List<TextEditingController> _controllers =
      List.generate(4, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(4, (_) => FocusNode());
  late final EmailVerificationService _verificationService;
  late final AuthService _authService;

  bool _isLoading = false;
  bool _isResending = false;
  bool _canResend = false;
  int _resendCountdown = 30;
  Timer? _resendTimer;
  String? _statusError;
  String? _statusSuccess;

  @override
  void initState() {
    super.initState();
    _verificationService =
        widget.verificationService ?? EmailVerificationService();
    _authService = widget.authService ?? AuthService();
    _startResendTimer();
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final n in _focusNodes) {
      n.dispose();
    }
    super.dispose();
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
    setState(() {
      _resendCountdown = 30;
      _canResend = false;
    });

    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendCountdown > 0) {
        setState(() => _resendCountdown--);
      } else {
        setState(() => _canResend = true);
        timer.cancel();
      }
    });
  }

  void _handleDigitChanged(int index, String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');

    if (_statusError != null || _statusSuccess != null) {
      setState(() {
        _statusError = null;
        _statusSuccess = null;
      });
    }

    // Support pasting full 4-digit OTP code cleanly into any field.
    if (digits.length > 1) {
      for (int i = 0; i < 4; i++) {
        _controllers[i].text = i < digits.length ? digits[i] : '';
      }
      final nextIndex = digits.length >= 4 ? 3 : digits.length;
      _focusNodes[nextIndex].requestFocus();
      if (digits.length >= 4) {
        _handleVerification();
      }
      return;
    }

    if (digits.isEmpty) {
      _controllers[index].clear();
      if (index > 0) {
        _focusNodes[index - 1].requestFocus();
      }
      return;
    }

    _controllers[index].text = digits[0];
    _controllers[index].selection = const TextSelection.collapsed(offset: 1);

    if (index < 3) {
      _focusNodes[index + 1].requestFocus();
    }

    final fullCode = _controllers.map((c) => c.text).join();
    if (fullCode.length == 4) {
      _handleVerification();
    }
  }

  Future<void> _handleVerification() async {
    if (_isLoading) return;
    final code = _controllers.map((c) => c.text).join();

    if (code.length != 4) {
      setState(() => _statusError = 'Please enter all 4 digits.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _statusError = null;
      _statusSuccess = null;
    });

    try {
      final response = await _verificationService.verifyEmail(
        email: widget.email,
        code: code,
      );

      if (!mounted) return;
      final statusCode = response['statusCode'] as int? ?? 500;
      final body = response['body'] as Map<String, dynamic>? ?? {};

      if (statusCode >= 200 && statusCode < 300) {
        final token = body['token']?.toString();
        final user = body['user'];

        if (token != null && token.isNotEmpty) {
          await _authService.saveToken(token);
          if (!mounted) return;
          if (user is Map<String, dynamic>) {
            Provider.of<UserProvider>(context, listen: false).setUser(user);
            unawaited(
              SharedPreferences.getInstance().then((prefs) async {
                await prefs.setBool('onboarded_user', true);
                await prefs.setString(_cachedUserKey, jsonEncode(user));
              }).catchError((_) {}),
            );
          }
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

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => LoginScreen(initialEmail: widget.email),
          ),
          (_) => false,
        );
        return;
      }

      setState(() {
        _statusError =
            body['message']?.toString() ?? 'Invalid or expired code.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _statusError = 'Verification failed: $e';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleResendCode() async {
    if (_isResending || !_canResend) return;

    setState(() {
      _isResending = true;
      _statusError = null;
      _statusSuccess = null;
    });

    try {
      final response = await _verificationService.resendCode(
        email: widget.email,
      );

      if (!mounted) return;
      final statusCode = response['statusCode'] as int? ?? 500;
      final body = response['body'] as Map<String, dynamic>? ?? {};

      if (statusCode >= 200 && statusCode < 300) {
        for (final c in _controllers) {
          c.clear();
        }
        _focusNodes[0].requestFocus();
        setState(() {
          _statusSuccess = 'A new 4-digit code has been sent.';
        });
        _startResendTimer();
      } else {
        setState(() {
          _statusError =
              body['message']?.toString() ?? 'Failed to resend code.';
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _statusError = 'Unable to resend code right now.';
      });
    } finally {
      if (mounted) {
        setState(() => _isResending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = AppDimens.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          AppHeaderBar(
            title: 'Verify Email',
            onBack: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const SignupScreen()),
                (_) => false,
              );
            },
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                horizontalPad,
                16,
                horizontalPad,
                24,
              ),
              child: ContentCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: const BoxDecoration(
                          color: AppColors.primaryLight,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          FeatherIcons.mail,
                          size: 26,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Check Your Inbox',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.h2,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Enter the 4-digit verification code sent to ${widget.email}',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodySmall.copyWith(height: 1.45),
                    ),
                    const SizedBox(height: 24),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 296),
                        child: Row(
                          children: [
                            for (int index = 0; index < 4; index++) ...[
                              if (index > 0) const SizedBox(width: 12),
                              Expanded(
                                child: AspectRatio(
                                  aspectRatio: 1.0,
                                  child: TextField(
                                    controller: _controllers[index],
                                    focusNode: _focusNodes[index],
                                    enabled: !_isLoading,
                                    expands: true,
                                    maxLines: null,
                                    minLines: null,
                                    textAlign: TextAlign.center,
                                    textAlignVertical:
                                        TextAlignVertical.center,
                                    textInputAction: index < 3
                                        ? TextInputAction.next
                                        : TextInputAction.done,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    style: AppTextStyles.h2.copyWith(
                                      fontSize: 22,
                                    ),
                                    decoration: InputDecoration(
                                      counterText: '',
                                      contentPadding: EdgeInsets.zero,
                                      filled: true,
                                      fillColor: AppColors.surfaceSubtle,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(
                                          AppDimens.radius,
                                        ),
                                        borderSide: const BorderSide(
                                          color: AppColors.border,
                                          width: AppDimens.borderWidthMedium,
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(
                                          AppDimens.radius,
                                        ),
                                        borderSide: const BorderSide(
                                          color: AppColors.border,
                                          width: AppDimens.borderWidthMedium,
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(
                                          AppDimens.radius,
                                        ),
                                        borderSide: const BorderSide(
                                          color: AppColors.primary,
                                          width: 1.8,
                                        ),
                                      ),
                                    ),
                                    onChanged: (v) =>
                                        _handleDigitChanged(index, v),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (_statusError != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        _statusError!,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.danger,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ] else if (_statusSuccess != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        _statusSuccess!,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.success,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    PrimaryButton(
                      text: _isLoading ? 'Verifying...' : 'Verify Email',
                      isLoading: _isLoading,
                      onPressed: _isLoading ? null : _handleVerification,
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          "Didn't receive the code? ",
                          style: AppTextStyles.bodySmall,
                        ),
                        GestureDetector(
                          onTap: (_isResending || !_canResend)
                              ? null
                              : _handleResendCode,
                          child: Text(
                            _isResending
                                ? 'Resending...'
                                : _canResend
                                    ? 'Resend'
                                    : 'Resend in ${_resendCountdown}s',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: (_isResending || !_canResend)
                                  ? AppColors.textMuted
                                  : AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
