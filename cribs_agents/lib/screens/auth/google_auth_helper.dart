import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/main.dart' show navigatorKey;
import 'package:cribs_agents/provider/agent_provider.dart';
import 'package:cribs_agents/screens/main_layout.dart';
import 'package:cribs_agents/services/auth_service.dart';
import 'package:cribs_agents/services/firebase_messaging_service.dart';
import 'package:cribs_agents/services/google_auth_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'complete_agent_profile_terms_screen.dart';

/// Shared Google Sign-In flow coordinator matching Cribs Arena's exact UI and
/// Agent session/onboarding state handling.
class GoogleAuthFlowHelper {
  GoogleAuthFlowHelper._();

  static const String _cachedAgentKey = 'cached_agent_profile';

  static Future<bool> signInWithGoogle(
    BuildContext context, {
    required AuthService authService,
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

    final result = await authService.loginWithGoogle(
      idToken: idToken,
      fcmToken: fcmToken,
      platform: platform,
    );

    if (!context.mounted) return true;

    Map<String, dynamic>? agentMap;
    if (result['user'] is Map<String, dynamic>) {
      agentMap = Map<String, dynamic>.from(result['user'] as Map);
    }

    final needsOnboarding = result['needs_onboarding'] == true ||
        AuthService.needsProfileOnboarding(agentMap);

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

    if (needsOnboarding) {
      final fullName = agentMap != null
          ? '${agentMap['first_name'] ?? ''} ${agentMap['last_name'] ?? ''}'
              .trim()
          : null;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => CompleteAgentProfileTermsScreen(
            authService: authService,
            onCompleted: onAuthenticated,
            initialEmail: agentMap?['email']?.toString(),
            initialName: fullName,
          ),
        ),
        (_) => false,
      );
      return true;
    }

    if (onAuthenticated != null) {
      onAuthenticated();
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
    return true;
  }
}

/// Clean outlined Google Sign-In button matching Cribs Arena pixel-for-pixel.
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

    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, -2.55, 1.85, false, paint);
    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, 2.35, 1.4, false, paint);
    paint.color = const Color(0xFF34A853);
    canvas.drawArc(rect, 0.55, 1.8, false, paint);
    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -0.1, 0.72, false, paint);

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
