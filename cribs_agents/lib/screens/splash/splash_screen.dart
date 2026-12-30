import 'dart:async';
import 'dart:convert';

import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/main.dart' show navigatorKey;
import 'package:cribs_agents/provider/agent_provider.dart';
import 'package:cribs_agents/screens/auth/complete_agent_profile_terms_screen.dart';
import 'package:cribs_agents/screens/auth/login_screen.dart';
import 'package:cribs_agents/screens/main_layout.dart';
import 'package:cribs_agents/screens/onboarding/onboarding_screen.dart';
import 'package:cribs_agents/services/auth_service.dart';
import 'package:cribs_agents/services/firebase_messaging_service.dart';
import 'package:cribs_agents/services/plan_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Fast, non-blocking startup splash screen matching Cribs Arena's architecture.
/// Hydrates cached agent profile immediately, routes straight to [MainLayout],
/// [CompleteAgentProfileTermsScreen], [LoginScreen], or [OnboardingScreen],
/// and syncs fresh session & subscription data in the background.
class SplashScreen extends StatefulWidget {
  final AuthService? authService;
  final PlanService? planService;
  final VoidCallback? onAuthenticated;

  const SplashScreen({
    super.key,
    this.authService,
    this.planService,
    this.onAuthenticated,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const String _cachedAgentKey = 'cached_agent_profile';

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
      final authService = widget.authService ?? AuthService();
      final results = await Future.wait([
        SharedPreferences.getInstance(),
        authService.getToken(),
        Future.delayed(const Duration(milliseconds: 260)),
      ]);

      if (!mounted) return;

      final prefs = results[0] as SharedPreferences;
      final authToken = results[1] as String?;
      final hasCompletedOnboarding = prefs.getBool('onboarded_agent') ?? false;

      if (authToken != null && authToken.isNotEmpty) {
        Map<String, dynamic>? cachedAgent;
        bool needsOnboarding = false;

        final cachedJson = prefs.getString(_cachedAgentKey);
        if (cachedJson != null && cachedJson.isNotEmpty) {
          try {
            final decoded = jsonDecode(cachedJson);
            if (decoded is Map<String, dynamic>) {
              cachedAgent = decoded;
              needsOnboarding = decoded['needs_onboarding'] == true ||
                  AuthService.needsProfileOnboarding(decoded);
              context
                  .read<AgentProvider>()
                  .setAgent(Agent.fromJson(cachedAgent));
            }
          } catch (_) {}
        }

        if (!needsOnboarding && !hasCompletedOnboarding) {
          unawaited(prefs.setBool('onboarded_agent', true));
        }

        final agentProvider = context.read<AgentProvider>();
        unawaited(
          _syncSessionInBackground(
            authToken: authToken,
            authService: authService,
            agentProvider: agentProvider,
            prefs: prefs,
          ),
        );

        if (needsOnboarding && widget.onAuthenticated == null) {
          final fullName = cachedAgent != null
              ? '${cachedAgent['first_name'] ?? ''} ${cachedAgent['last_name'] ?? ''}'
                  .trim()
              : null;
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => CompleteAgentProfileTermsScreen(
                authService: authService,
                initialName: fullName,
                initialEmail: cachedAgent?['email']?.toString(),
              ),
            ),
          );
          return;
        }

        if (widget.onAuthenticated != null) {
          widget.onAuthenticated!();
          return;
        }

        final lat =
            double.tryParse(cachedAgent?['latitude']?.toString() ?? '0') ?? 0.0;
        final lng =
            double.tryParse(cachedAgent?['longitude']?.toString() ?? '0') ??
                0.0;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => MainLayout(
              userLatitude: lat,
              userLongitude: lng,
            ),
          ),
        );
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
    required AuthService authService,
    required AgentProvider agentProvider,
    required SharedPreferences prefs,
  }) async {
    try {
      final planService = widget.planService ?? PlanService();
      final results = await Future.wait<dynamic>([
        authService.fetchUserData().timeout(const Duration(seconds: 6)),
        planService
            .getCurrentSubscription()
            .timeout(const Duration(seconds: 6))
            .catchError((_) => null),
      ]);

      final userData = results[0];
      if (userData is Map<String, dynamic> && userData['data'] != null) {
        final profile = Map<String, dynamic>.from(userData['data'] as Map);
        agentProvider.setAgent(Agent.fromJson(profile));
        await prefs.setString(_cachedAgentKey, jsonEncode(profile));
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
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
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
                      'assets/images/cribs_agents_logo_dark.png',
                      width: (screenWidth * 0.50).clamp(160.0, 240.0),
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(height: AppDimens.screenPaddingV),
                    Text(
                      'List Properties • Connect with Clients',
                      textAlign: TextAlign.center,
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
      ),
    );
  }
}
