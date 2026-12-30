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
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'complete_profile_terms_screen.dart';

/// Shared Google Sign-In flow coordinator used by both SignupScreen and LoginScreen.
class GoogleAuthFlowHelper {
  GoogleAuthFlowHelper._();

  static const String _cachedUserKey = 'cached_user_profile';

  /// Authenticates via Google, exchanges ID token for Sanctum token, updates state,
  /// and routes either to [CompleteProfileTermsScreen] or [MainLayout].
  /// Returns `false` if the user cancelled the picker cleanly.
  static Future<bool> signInWithGoogle(
    BuildContext context, {
    required UserAuthService authService,
    required GoogleAuthService googleAuthService,
    VoidCallback? onAuthenticated,
  }) async {
    final idToken = await googleAuthService.signInAndGetIdToken();
    if (idToken == null || idToken.isEmpty) {
      return false;
    }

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

    final result = await authService.loginService.loginWithGoogle(
      idToken: idToken,
      fcmToken: fcmToken,
      platform: platform,
    );

    if (!context.mounted) return true;

    Map<String, dynamic>? userMap;
    if (result['user'] is Map<String, dynamic>) {
      userMap = Map<String, dynamic>.from(result['user'] as Map);
    }
    final needsOnboarding = result['needs_onboarding'] == true ||
        (userMap != null &&
            ((userMap['phone']?.toString().trim().isEmpty ?? true) ||
                (userMap['area']?.toString().trim().isEmpty ?? true) ||
                (userMap['agreed_to_terms_version']?.toString().trim().isEmpty ??
                    true)));

    if (userMap != null) {
      userMap['needs_onboarding'] = needsOnboarding;
      Provider.of<UserProvider>(context, listen: false).setUser(userMap);
      unawaited(
        SharedPreferences.getInstance().then((prefs) async {
          await prefs.setBool('onboarded_user', true);
          await prefs.setString(_cachedUserKey, jsonEncode(userMap));
        }).catchError((_) {}),
      );
    }

    unawaited(
      FirebaseMessagingService(navigatorKey)
          .sendTokenToServer()
          .catchError((_) {}),
    );

    if (needsOnboarding) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => CompleteProfileTermsScreen(
            authService: authService,
            onCompleted: onAuthenticated,
            initialEmail: userMap?['email']?.toString(),
            initialName: userMap?['full_name']?.toString(),
          ),
        ),
        (_) => false,
      );
      return true;
    }

    if (onAuthenticated != null) {
      onAuthenticated();
    } else {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const MainLayout()),
        (_) => false,
      );
    }
    return true;
  }
}

/// Clean outlined Google Sign-In button using a painted G emblem (no SVG dependency).
class GoogleSignInButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool isLoading;
  final String label;

  const GoogleSignInButton({
    super.key,
    required this.onPressed,
    this.isLoading = false,
    this.label = 'Continue with Google',
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: isLoading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.textPrimary,
          side: const BorderSide(
            color: AppColors.borderMedium,
            width: 1.2,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimens.radius),
          ),
        ),
        child: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: AppColors.primary,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const _GoogleGMark(size: 19),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.button.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _GoogleGMark extends StatelessWidget {
  final double size;

  const _GoogleGMark({required this.size});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _GoogleGMarkPainter(),
    );
  }
}

class _GoogleGMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.42;
    final strokeWidth = size.width * 0.2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    // Red top-left arc
    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, -2.55, 1.85, false, paint);
    // Yellow left arc
    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, 2.35, 1.4, false, paint);
    // Green bottom arc
    paint.color = const Color(0xFF34A853);
    canvas.drawArc(rect, 0.55, 1.8, false, paint);
    // Blue right arc
    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -0.1, 0.72, false, paint);

    // Blue horizontal bar
    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.square;
    canvas.drawLine(
      Offset(center.dx + size.width * 0.02, center.dy),
      Offset(center.dx + radius, center.dy),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
