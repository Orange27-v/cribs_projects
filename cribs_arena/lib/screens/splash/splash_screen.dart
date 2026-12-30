import 'dart:async';
import 'dart:convert';

import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/main.dart';
import 'package:cribs_arena/provider/user_provider.dart';
import 'package:cribs_arena/screens/auth/complete_profile_terms_screen.dart';
import 'package:cribs_arena/screens/auth/login_screen.dart';
import 'package:cribs_arena/screens/main_layout.dart';
import 'package:cribs_arena/screens/onboarding/onboarding_screen.dart';
import 'package:cribs_arena/services/firebase_messaging_service.dart';
import 'package:cribs_arena/services/payment_service.dart';
import 'package:cribs_arena/services/user_auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Fast, non-blocking startup splash screen.
/// Hydrates cached user state immediately, routes straight to [MainLayout],
/// [LoginScreen], or [OnboardingScreen] without blocking on network requests
/// or permission interstitials, and syncs fresh session data in the background.
class SplashScreen extends StatefulWidget {
  final UserAuthService? authService;
  final PaymentService? paymentService;
  final VoidCallback? onAuthenticated;

  const SplashScreen({
    super.key,
    this.authService,
    this.paymentService,
    this.onAuthenticated,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const String _cachedUserKey = 'cached_user_profile';
  double _opacity = 0.0;
  double _scale = 0.92;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _opacity = 1.0;
        _scale = 1.0;
      });
    });
    _resolveLaunchRoute();
  }

  Future<void> _resolveLaunchRoute() async {
    try {
      final authService = widget.authService ?? UserAuthService();
      final results = await Future.wait([
        SharedPreferences.getInstance(),
        authService.getToken(),
        Future.delayed(const Duration(milliseconds: 260)),
      ]);

      if (!mounted) return;

      final prefs = results[0] as SharedPreferences;
      final authToken = results[1] as String?;
      final hasCompletedOnboarding = prefs.getBool('onboarded_user') ?? false;

      if (authToken != null && authToken.isNotEmpty) {
        // Hydrate cached user profile immediately for zero-lag home render.
        bool needsOnboarding = false;
        final cachedJson = prefs.getString(_cachedUserKey);
        if (cachedJson != null && cachedJson.isNotEmpty) {
          try {
            final decoded = jsonDecode(cachedJson);
            if (decoded is Map<String, dynamic>) {
              needsOnboarding = decoded['needs_onboarding'] == true;
              Provider.of<UserProvider>(context, listen: false)
                  .setUser(decoded);
            }
          } catch (_) {}
        }

        if (!hasCompletedOnboarding) {
          unawaited(prefs.setBool('onboarded_user', true));
        }

        final userProvider =
            Provider.of<UserProvider>(context, listen: false);
        unawaited(
          _syncSessionInBackground(
            authToken: authToken,
            authService: authService,
            userProvider: userProvider,
            prefs: prefs,
          ),
        );

        if (needsOnboarding && widget.onAuthenticated == null) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => CompleteProfileTermsScreen(
                authService: authService,
              ),
            ),
          );
          return;
        }

        if (widget.onAuthenticated != null) {
          widget.onAuthenticated!();
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const MainLayout()),
          );
        }
        return;
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => hasCompletedOnboarding
              ? const LoginScreen()
              : const OnboardingScreen(),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const OnboardingScreen()),
      );
    }
  }

  Future<void> _syncSessionInBackground({
    required String authToken,
    required UserAuthService authService,
    required UserProvider userProvider,
    required SharedPreferences prefs,
  }) async {
    try {
      final paymentService = widget.paymentService ?? PaymentService();
      final results = await Future.wait<dynamic>([
        authService.fetchUserData().timeout(const Duration(seconds: 6)),
        paymentService
            .getPaymentKeys()
            .timeout(const Duration(seconds: 6))
            .catchError((_) => <String, String>{}),
      ]);

      final userData = results[0];
      if (userData is Map<String, dynamic> && userData['data'] != null) {
        final profile = Map<String, dynamic>.from(userData['data'] as Map);
        userProvider.setUser(profile);
        await prefs.setString(_cachedUserKey, jsonEncode(profile));
      }

      final paymentKeys = results[1] as Map<String, String>;
      String? publicKey = paymentKeys['publicKey'];
      if ((publicKey == null || publicKey.isEmpty) && dotenv.isInitialized) {
        publicKey = dotenv.env['PAYSTACK_PUBLIC_KEY'];
      }
      if (publicKey != null && publicKey.isNotEmpty) {
        userProvider.setPaymentKeys(publicKey, '');
      }
    } catch (_) {
      // Perpetual login preserves cached state on transient background sync errors.
    }

    try {
      await FirebaseMessagingService(navigatorKey)
          .sendPendingFCMToken(authToken)
          .timeout(const Duration(seconds: 3));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: (screenWidth * 0.14).clamp(32.0, 96.0),
          ),
          child: AnimatedOpacity(
            opacity: _opacity,
            duration: const Duration(milliseconds: 220),
            child: AnimatedScale(
              scale: _scale,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/images/cribs_arena_logo_dark.png',
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: AppDimens.screenPaddingV),
                  Text(
                    'Verified Homes • Trusted Agents',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textMuted,
                      letterSpacing: 0.6,
                    ),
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
