import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/widgets/content_card.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../auth/login_screen.dart';
import '../auth/signup_screen.dart';

/// Clean, fast onboarding entry leading straight into signup or login,
/// aligned with Cribs Arena's layout, proportions, and card framing.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOutCubic,
    );
    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _markOnboarded() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('onboarded_agent', true);
    } catch (_) {}
  }

  void _navigateToSignup() {
    _markOnboarded();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SignupScreen()),
    );
  }

  void _navigateToLogin() {
    _markOnboarded();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPad = AppDimens.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Padding(
            padding: EdgeInsets.fromLTRB(horizontalPad, 12, horizontalPad, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Brand Header + Outlined Sign In Pill
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Image.asset(
                      'assets/images/cribs_agents_logo_dark.png',
                      height: 30,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => Text(
                        'Cribs Agents',
                        style: AppTextStyles.h3.copyWith(fontSize: 18),
                      ),
                    ),
                    OutlinedButton(
                      onPressed: _navigateToLogin,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(
                          color: AppColors.primary,
                          width: AppDimens.borderWidthMedium,
                        ),
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppDimens.radiusPill),
                        ),
                      ),
                      child: Text(
                        'Sign In',
                        style: AppTextStyles.button.copyWith(
                          color: AppColors.primary,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Hero Graphic Card (magnifying glass centered cleanly inside ContentCard)
                Expanded(
                  child: ContentCard(
                    expandChild: true,
                    padding: EdgeInsets.all(horizontalPad),
                    backgroundColor: AppColors.surface,
                    child: Center(
                      child: Image.asset(
                        'assets/images/agents_glass_2.png',
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                          FeatherIcons.briefcase,
                          size: 56,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),

                Text(
                  'LIST PROPERTIES &\nGROW YOUR BUSINESS',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.h1.copyWith(
                    fontSize: screenWidth < 360 ? 20 : 22,
                    height: 1.25,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Showcase verified listings on the map, connect directly with serious clients, and manage inspections & payouts.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMedium.copyWith(height: 1.5),
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  text: 'Get Started',
                  icon: const Icon(FeatherIcons.arrowRight, size: 17),
                  onPressed: _navigateToSignup,
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
