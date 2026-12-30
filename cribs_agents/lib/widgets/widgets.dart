import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../constants.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_dimens.dart';
import '../core/constants/app_text_styles.dart';
import '../core/utils/formatters.dart';
import 'app_header_bar.dart';
import 'full_screen_image_viewer.dart';
import 'settings_kit.dart';

class CircleImageContainer extends StatelessWidget {
  final String imagePath;
  final double size;
  final EdgeInsetsGeometry? padding;

  const CircleImageContainer({
    super.key,
    required this.imagePath,
    this.size = kSizedBoxH100,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: kCircleBg.withValues(alpha: 0.8),
        shape: BoxShape.circle,
        boxShadow: kCircleBoxShadow,
      ),
      padding: padding ?? kPaddingAll32,
      child: Image.asset(
        imagePath,
        height: size,
        width: size,
        fit: BoxFit.contain,
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final Widget? icon;
  final bool isLoading;
  final Color? backgroundColor;
  const PrimaryButton({
    super.key,
    required this.text,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: double.infinity,
        minHeight: AppDimens.buttonHeight,
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor ?? AppColors.primary,
          foregroundColor: AppColors.textInverse,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimens.radiusPill),
          ),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20),
        ),
        child: isLoading
            ? const CustomLoadingIndicator(
                size: 22.0,
                strokeWidth: 2.2,
                color: AppColors.textInverse,
                backgroundColor: Colors.transparent,
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.button.copyWith(
                        color: AppColors.textInverse,
                      ),
                    ),
                  ),
                  if (icon != null) ...[
                    const SizedBox(width: 8),
                    IconTheme(
                      data: const IconThemeData(
                        color: AppColors.textInverse,
                        size: 18,
                      ),
                      child: icon!,
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

class DialogButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final Color? backgroundColor;
  final Color? foregroundColor;
  const DialogButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.backgroundColor,
    this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor ?? kLightPurple,
          foregroundColor: foregroundColor ?? kBlack,
          elevation: kElevation0,
          shape: const RoundedRectangleBorder(
            borderRadius: kRadius16,
          ),
          minimumSize: const Size.fromHeight(kSizedBoxH48),
        ),
        child: Text(text),
      ),
    );
  }
}

class OutlinedActionButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Widget? iconWidget;
  final Color? borderColor;
  final Color? textColor;
  final Color? backgroundColor;
  final double borderRadius;
  final double? borderWidth;

  const OutlinedActionButton({
    super.key,
    required this.text,
    this.onPressed,
    this.icon,
    this.iconWidget,
    this.borderColor,
    this.textColor,
    this.backgroundColor,
    this.borderRadius = kRadiusDouble30,
    this.borderWidth,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: backgroundColor ?? Colors.transparent,
        side: BorderSide(
            color: borderColor ?? kPrimaryColor,
            width: borderWidth ?? kStrokeWidth1_5),
        minimumSize: const Size.fromHeight(kSizedBoxH48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (iconWidget != null) ...[
            iconWidget!,
            const SizedBox(width: kSizedBoxW8),
          ] else if (icon != null) ...[
            Icon(icon, color: textColor ?? kPrimaryColor, size: kIconSize20),
            const SizedBox(width: kSizedBoxW8),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.button.copyWith(
                color: textColor ?? AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AgreementCheckbox extends StatelessWidget {
  final bool agreed;
  final VoidCallback onTap;
  final String termsText;
  final String privacyText;
  const AgreementCheckbox({
    super.key,
    required this.agreed,
    required this.onTap,
    this.termsText = 'Terms of Service',
    this.privacyText = 'Privacy Policy',
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: kDuration200ms,
            width: kSize24,
            height: kSize24,
            decoration: BoxDecoration(
              color: agreed ? kPrimaryColor : Colors.transparent,
              border: Border.all(
                color: agreed ? kPrimaryColor : kGrey,
                width: kSizedBoxH2,
              ),
              borderRadius: kRadius4,
            ),
            child: agreed
                ? const Icon(Icons.check, color: kWhite, size: kIconSize16)
                : null,
          ),
        ),
        const SizedBox(width: kSizedBoxW12),
        Expanded(
          child: GestureDetector(
            onTap: onTap,
            child: RichText(
              text: TextSpan(
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textPrimary,
                  height: 1.4,
                ),
                children: [
                  const TextSpan(text: 'I have read and agree to the '),
                  TextSpan(
                    text: termsText,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const TextSpan(text: ' and '),
                  TextSpan(
                    text: privacyText,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// --- New Reusable Widgets for Authentication Screens ---
// In widgets.dart
class AuthTopBar extends StatelessWidget {
  final String buttonText;
  final VoidCallback onButtonPressed;
  final double
      horizontalPadding; // This is the parameter causing the error if not provided

  const AuthTopBar({
    super.key,
    required this.buttonText,
    required this.onButtonPressed,
    this.horizontalPadding = kSizedBoxH0,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding, vertical: kPaddingV5.vertical),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Image.asset('assets/images/location_icon.png', height: kSizedBoxH40),
          TextButton(
            onPressed: onButtonPressed,
            style: TextButton.styleFrom(
              side: const BorderSide(
                  color: kPrimaryColor, width: kStrokeWidth1_5),
              shape: const RoundedRectangleBorder(
                borderRadius: kRadius30,
              ),
              splashFactory: NoSplash.splashFactory,
            ),
            child: Text(
              buttonText,
              style: kAuthTextButtonStyle,
            ),
          ),
        ],
      ),
    );
  }
}

class AuthHeader extends StatelessWidget {
  final String? title;
  const AuthHeader({super.key, this.title});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Image.asset(
          'assets/images/cribs_agents_logo_dark.png',
          height: kSizedBoxH40,
          fit: BoxFit.contain,
        ),
        const SizedBox(height: kSizedBoxH8),
        Image.asset(
          'assets/images/avatar_person.png',
          height: kSizedBoxH50,
          width: kSizedBoxW50,
        ),
        const SizedBox(height: kSizedBoxH20),
        if (title != null)
          Text(
            title!,
            textAlign: TextAlign.center,
            style: kAuthHeaderTitleStyle,
          ),
        if (title != null) const SizedBox(height: kSizedBoxH8),
      ],
    );
  }
}

class CustomTextField extends StatelessWidget {
  final TextEditingController? controller;
  final String? hintText;
  final String? labelText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final TextInputType? keyboardType;
  final bool readOnly;
  final VoidCallback? onTap; // Make this nullable
  final bool filled;
  final Color? fillColor;
  final String? initialValue;
  final String? Function(String?)? validator;
  final bool obscureText;
  final int? maxLines;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;
  final bool enabled;
  final void Function(String)? onChanged;

  // Add the private field to store the value

  const CustomTextField({
    super.key,
    this.controller,
    this.hintText,
    this.labelText,
    this.prefixIcon,
    this.suffixIcon,
    this.keyboardType,
    this.readOnly = false,
    this.onTap, // Now correctly nullable
    this.filled = false,
    this.fillColor,
    this.initialValue,
    this.validator,
    this.obscureText = false,
    this.maxLines,
    this.maxLength,
    this.inputFormatters,
    this.enabled = true,
    this.onChanged,
  }); // Assign the constructor argument to the private field

  // Define the getter for 'enabled'

  @override
  Widget build(BuildContext context) {
    final effectiveFillColor = fillColor ?? AppColors.surface;
    return TextFormField(
      controller: controller,
      readOnly: readOnly,
      onTap: onTap,
      keyboardType: keyboardType,
      initialValue: initialValue,
      validator: validator,
      obscureText: obscureText,
      maxLines: maxLines,
      maxLength: maxLength,
      inputFormatters: inputFormatters,
      enabled: enabled,
      onChanged: onChanged,
      style: AppTextStyles.bodyLarge.copyWith(color: AppColors.textPrimary),
      decoration: InputDecoration(
        hintText: hintText,
        labelText: labelText,
        hintStyle: AppTextStyles.bodyMedium.copyWith(color: AppColors.textMuted),
        labelStyle: AppTextStyles.bodyMedium,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimens.radius),
          borderSide: const BorderSide(
            color: AppColors.border,
            width: AppDimens.borderWidth,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimens.radius),
          borderSide: const BorderSide(
            color: AppColors.border,
            width: AppDimens.borderWidth,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimens.radius),
          borderSide: const BorderSide(
            color: AppColors.primary,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimens.radius),
          borderSide: const BorderSide(
            color: AppColors.danger,
            width: AppDimens.borderWidthMedium,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimens.radius),
          borderSide: const BorderSide(
            color: AppColors.danger,
            width: 1.5,
          ),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        prefixIcon: prefixIcon != null
            ? Icon(prefixIcon, size: 18, color: AppColors.textSecondary)
            : null,
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: effectiveFillColor,
      ),
    );
  }
}

class CustomPasswordField extends StatefulWidget {
  final String labelText;
  final String hintText;
  final TextEditingController? controller;
  final String? Function(String?)? validator;
  final List<TextInputFormatter>? inputFormatters;
  final bool enabled;

  const CustomPasswordField({
    super.key,
    required this.labelText,
    required this.hintText,
    this.controller,
    this.validator,
    this.inputFormatters,
    this.enabled = true,
  });

  @override
  State<CustomPasswordField> createState() => _CustomPasswordFieldState();
}

class _CustomPasswordFieldState extends State<CustomPasswordField> {
  bool _obscureText = true;

  @override
  Widget build(BuildContext context) {
    return CustomTextField(
      labelText: widget.labelText,
      hintText: widget.hintText,
      controller: widget.controller,
      obscureText: _obscureText,
      maxLines: 1,
      keyboardType: TextInputType.visiblePassword,
      validator: widget.validator,
      inputFormatters: widget.inputFormatters,
      enabled: widget.enabled,
      suffixIcon: IconButton(
        icon: Icon(
          _obscureText ? Icons.visibility_off : Icons.visibility,
          color: kGrey500,
          size: kIconSize24,
        ),
        onPressed: () {
          setState(() {
            _obscureText = !_obscureText;
          });
        },
      ),
    );
  }
}

class AuthDisclaimerText extends StatelessWidget {
  final String text;
  final String linkText;
  final VoidCallback onLinkTap;

  const AuthDisclaimerText({
    super.key,
    required this.text,
    required this.linkText,
    required this.onLinkTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: kPaddingAll24,
      child: GestureDetector(
        onTap: onLinkTap,
        child: RichText(
          textAlign: TextAlign.center,
          text: TextSpan(
            text: text,
            style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                  color: kGrey500,
                ),
            children: [
              TextSpan(
                text: ' $linkText',
                style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                      color: kPrimaryColor,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class OtpTextField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  const OtpTextField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.sizeOf(context).width;
    final boxSide = (screenW * 0.13).clamp(46.0, 60.0);

    return SizedBox(
      width: boxSide,
      height: boxSide,
      child: Container(
        decoration: BoxDecoration(
          color: kWhite,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border, width: 1.0),
        ),
        child: Center(
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textAlign: TextAlign.center,
            maxLength: 1,
            style: GoogleFonts.urbanist(
              fontSize: kFontSize22,
              fontWeight: FontWeight.w700,
              color: kBlack87,
            ),
            decoration: const InputDecoration(
              counterText: '',
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              isDense: true,
              filled: false,
            ),
            onChanged: onChanged,
          ),
        ),
      ),
    );
  }
}

class LabeledTextField extends StatelessWidget {
  final String label;
  final String hintText;
  final TextEditingController? controller;
  final bool obscureText;
  final Widget? suffixIcon;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final int? maxLines;
  final List<TextInputFormatter>? inputFormatters;
  final bool enabled;
  final bool readOnly;
  final VoidCallback? onTap;

  const LabeledTextField({
    super.key,
    required this.label,
    required this.hintText,
    this.controller,
    this.obscureText = false,
    this.suffixIcon,
    this.keyboardType,
    this.validator,
    this.maxLines,
    this.inputFormatters,
    this.enabled = true,
    this.readOnly = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.titleSmall!.copyWith(
                fontWeight: FontWeight.w500,
                color: kDarkBlue,
              ),
        ),
        const SizedBox(height: kSizedBoxH8),
        CustomTextField(
          hintText: hintText,
          labelText: '', // Label is handled by the Column's Text widget
          controller: controller,
          obscureText: obscureText,
          suffixIcon: suffixIcon,
          keyboardType: keyboardType,
          validator: validator,
          maxLines: maxLines,
          inputFormatters: inputFormatters,
          enabled: enabled,
          readOnly: readOnly,
          onTap: onTap,
        ),
      ],
    );
  }
}

class VerifiedBadge extends StatelessWidget {
  const VerifiedBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: kPaddingH8V4,
      decoration: BoxDecoration(
        color: Colors.green.shade100,
        borderRadius: kRadius12,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            FeatherIcons.checkCircle,
            size: kIconSize14,
            color: Colors.green.shade700,
          ),
          const SizedBox(width: kSizedBoxW4),
          Text(
            'Verified',
            style: GoogleFonts.urbanist(
              color: Colors.green.shade700,
              fontSize: kFontSize10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Clean circular loading indicator without surrounding container padding or shadows.
class CustomLoadingIndicator extends StatelessWidget {
  final double size;
  final double strokeWidth;
  final Color? color;
  final Color? backgroundColor;

  const CustomLoadingIndicator({
    super.key,
    this.size = 28.0,
    this.strokeWidth = 2.8,
    this.color,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final Color resolvedColor = color ?? AppColors.primary;
    final Color trackColor =
        backgroundColor ?? resolvedColor.withValues(alpha: 0.16);

    return SizedBox(
      width: size,
      height: size,
      child: CircularProgressIndicator(
        strokeWidth: strokeWidth,
        strokeCap: StrokeCap.round,
        color: resolvedColor,
        backgroundColor: trackColor,
      ),
    );
  }
}

/// A modern loading dialog with consistent branding
/// Displayed as an overlay during long-running async operations
class LoadingDialog extends StatelessWidget {
  final String message;
  final Color? color;

  const LoadingDialog({
    super.key,
    required this.message,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: PopScope(
        canPop: false,
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppDimens.radius),
              border: Border.all(
                color: AppColors.border,
                width: AppDimens.borderWidth,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CustomLoadingIndicator(
                  size: 44,
                  strokeWidth: 3.5,
                ),
                const SizedBox(height: 16),
                Text(
                  message,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AnimatedFloatingActionButton extends StatefulWidget {
  final VoidCallback onPressed;
  final bool isLoading;
  final String? customText;
  final IconData? customIcon;
  final String? customSvgPath;

  const AnimatedFloatingActionButton({
    super.key,
    required this.onPressed,
    this.isLoading = false,
    this.customText,
    this.customIcon,
    this.customSvgPath,
  });

  @override
  State<AnimatedFloatingActionButton> createState() =>
      _AnimatedFloatingActionButtonState();
}

class ViewAgentProfileButton extends StatelessWidget {
  final VoidCallback onPressed;
  final bool isLoading;
  const ViewAgentProfileButton(
      {super.key, required this.onPressed, this.isLoading = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: kPaddingH16V8,
      child: SizedBox(
        width: double.infinity,
        height: kSizedBoxH48,
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: isLoading
                ? kPrimaryColor.withValues(alpha: 0.8)
                : kPrimaryColor,
            shape: const RoundedRectangleBorder(
              borderRadius: kRadius28,
            ),
            elevation: 0,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                FeatherIcons.user,
                size: kIconSize20,
                color: kWhite,
              ),
              const SizedBox(width: kSizedBoxW8),
              Text(
                kViewAgentProfileText,
                style: GoogleFonts.urbanist(
                  color: kWhite,
                  fontSize: kFontSize14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnimatedFloatingActionButtonState
    extends State<AnimatedFloatingActionButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: kDuration150ms,
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: kScaleAnimationEnd095,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    if (!widget.isLoading) {
      _animationController.forward();
    }
  }

  void _handleTapUp(TapUpDetails details) {
    if (!widget.isLoading) {
      _animationController.reverse();
    }
  }

  void _handleTapCancel() {
    if (!widget.isLoading) {
      _animationController.reverse();
    }
  }

  Widget _buildIcon() {
    if (widget.isLoading) {
      return const CustomLoadingIndicator(
        size: 20,
        strokeWidth: 2,
        color: kWhite,
        backgroundColor: Colors.transparent,
      );
    }

    if (widget.customSvgPath != null) {
      return Icon(
        featherIconForAssetPath(widget.customSvgPath!),
        color: kWhite,
        size: kIconSize20,
      );
    }

    if (widget.customIcon != null) {
      return Icon(
        widget.customIcon,
        color: kWhite,
        size: kIconSize20,
      );
    }

    return const Icon(
      FeatherIcons.search,
      color: kWhite,
      size: kIconSize20,
    );
  }

  String _getButtonText() {
    if (widget.isLoading) {
      return kSearchingText;
    }
    return widget.customText ?? kFindAgentsNearMeText;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: kPaddingH16V8,
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: GestureDetector(
              onTapDown: _handleTapDown,
              onTapUp: _handleTapUp,
              onTapCancel: _handleTapCancel,
              onTap: widget.isLoading ? null : widget.onPressed,
                  child: AnimatedContainer(
                    duration: kDuration200ms,
                    width: double.infinity,
                    height: AppDimens.buttonHeight,
                    decoration: BoxDecoration(
                      color: widget.isLoading
                          ? AppColors.primary.withValues(alpha: 0.85)
                          : AppColors.primary,
                      borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                        onTap: widget.isLoading ? null : widget.onPressed,
                        splashColor: kWhiteOpacity01,
                        highlightColor: kWhiteOpacity005,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _buildIcon(),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Text(
                                  _getButtonText(),
                                  style: AppTextStyles.button.copyWith(
                                    color: AppColors.textInverse,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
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
        },
      ),
    );
  }
}

/// A widget to display a price formatted with currency symbol and decimal digits.
///
/// Requires the `intl: ^0.18.0` package to be added to pubspec.yaml.
class FormattedPrice extends StatelessWidget {
  final double price;
  final TextStyle? style;
  final String symbol;

  const FormattedPrice({
    super.key,
    required this.price,
    this.style,
    this.symbol = nairaSymbol, // Default to Naira symbol based on existing code
  });

  @override
  Widget build(BuildContext context) {
    final formatCurrency = NumberFormat.currency(
      symbol: symbol,
      decimalDigits: 2,
    );
    final formattedPrice = formatCurrency.format(price);

    return Text(
      formattedPrice,
      style: style,
    );
  }
}

class PrimaryAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Widget? title;
  final List<Widget>? actions;
  final Widget? leading;
  final bool centerTitle;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double elevation;
  final SystemUiOverlayStyle? systemOverlayStyle;

  const PrimaryAppBar({
    super.key,
    this.title,
    this.actions,
    this.leading,
    this.centerTitle = true,
    this.backgroundColor,
    this.foregroundColor,
    this.elevation = kElevation05,
    this.systemOverlayStyle,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveBackgroundColor = backgroundColor ?? AppColors.surface;
    final effectiveForegroundColor = foregroundColor ?? AppColors.textPrimary;

    return AppHeaderBar(
      titleWidget: title != null
          ? DefaultTextStyle(
              style: AppTextStyles.headerTitle.copyWith(
                color: effectiveForegroundColor,
                fontSize: 19,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              child: title!,
            )
          : null,
      leading: leading,
      showBack: leading == null,
      leadingIcon: FeatherIcons.arrowLeft,
      centerTitle: centerTitle,
      backgroundColor: effectiveBackgroundColor,
      actions: actions,
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(58.0);
}

/// Helper function to convert exceptions to user-friendly messages
String getErrorMessage(dynamic error) {
  if (error == null) return 'Something went wrong. Please try again.';

  String errorString = error.toString();

  // Handle NetworkException
  if (errorString.contains('NetworkException')) {
    if (errorString.contains('timeout') || errorString.contains('timed out')) {
      return 'Connection timed out. Please check your internet and try again.';
    } else if (errorString.contains('noConnection') ||
        errorString.contains('No internet') ||
        errorString.contains('SocketException') ||
        errorString.contains('Failed host lookup')) {
      return 'No internet connection. Please check your network settings.';
    } else if (errorString.contains('unauthorized') ||
        errorString.contains('401') ||
        errorString.contains('403')) {
      return 'Session expired. Please log in again.';
    } else if (errorString.contains('notFound') ||
        errorString.contains('404')) {
      return 'The requested information could not be found.';
    } else if (errorString.contains('serverError') ||
        errorString.contains('500') ||
        errorString.contains('530') ||
        errorString.contains('Internal Server Error')) {
      return 'Server error. Please try again later.';
    } else if (errorString.contains('badRequest') ||
        errorString.contains('400')) {
      return 'Invalid request. Please try again.';
    }
  }

  // Handle other common exceptions
  if (errorString.contains('TimeoutException') ||
      errorString.contains('timeout')) {
    return 'Connection timed out. Please check your internet and try again.';
  }

  if (errorString.contains('SocketException') ||
      errorString.contains('Failed host lookup') ||
      errorString.contains('Network is unreachable')) {
    return 'No internet connection. Please check your network settings.';
  }

  if (errorString.contains('FormatException') ||
      errorString.contains('Invalid JSON')) {
    return 'Unable to process server response. Please try again.';
  }

  // Clean up generic exception messages
  String cleanMessage = errorString
      .replaceFirst('Exception: ', '')
      .replaceFirst('NetworkException: ', '')
      .replaceFirst(RegExp(r'\(type:.*\)'), '')
      // Remove error codes like "530 - error code: 1033"
      .replaceAll(RegExp(r'\d{3}\s*-\s*error code:\s*\d+'), '')
      // Remove standalone HTTP status codes
      .replaceAll(RegExp(r'\b[45]\d{2}\b'), '')
      // Remove "Failed to load X:" prefix
      .replaceFirst(RegExp(r'^Failed to load [^:]+:\s*'), '')
      .trim();

  // If the cleaned message is too technical, empty, or still contains error codes, return a generic message
  if (cleanMessage.isEmpty ||
      cleanMessage.length > 100 ||
      cleanMessage.contains('Instance of') ||
      cleanMessage.contains('Null check operator') ||
      cleanMessage.contains('error code:') ||
      RegExp(r'\d{3,}').hasMatch(cleanMessage)) {
    return 'Something went wrong. Please try again.';
  }

  return cleanMessage;
}

/// A widget to display network errors with pull-to-refresh functionality
class NetworkErrorWidget extends StatelessWidget {
  final String? errorMessage;
  final VoidCallback onRefresh;
  final String? title;
  final IconData? icon;

  const NetworkErrorWidget({
    super.key,
    this.errorMessage,
    required this.onRefresh,
    this.title,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final displayMessage = errorMessage != null
        ? getErrorMessage(errorMessage)
        : 'Something went wrong. Please try again.';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: CardContainer(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.border,
                    width: AppDimens.borderWidth,
                  ),
                ),
                padding: const EdgeInsets.all(20),
                child: Icon(
                  icon ?? FeatherIcons.wifiOff,
                  size: 36,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 16),
              if (title != null) ...[
                Text(
                  title!,
                  style: AppTextStyles.h3.copyWith(fontSize: 17),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
              ],
              Text(
                displayMessage,
                style: AppTextStyles.bodyMedium.copyWith(height: 1.5),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              OutlinedActionButton(
                text: 'Retry',
                icon: FeatherIcons.refreshCw,
                onPressed: onRefresh,
                borderColor: AppColors.primary,
                textColor: AppColors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class OptionTile extends StatelessWidget {
  final String svgPath;
  final String title;
  final String? subtitle; // Make subtitle optional
  final VoidCallback? onTap;
  final Widget? trailing;

  const OptionTile({
    super.key,
    required this.svgPath,
    required this.title,
    this.subtitle,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: subtitle != null
            ? kSizedBoxH80
            : kSizedBoxH48, // Adjust height based on subtitle
        padding: kPaddingH16,
        decoration: BoxDecoration(
          color: onTap != null ? kWhite : kGrey100,
          borderRadius: kRadius12,
          border: Border.all(
            color: AppColors.border,
            width: AppDimens.borderWidth,
          ),
          boxShadow: onTap != null
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.025),
                    offset: const Offset(0, 1),
                    blurRadius: 4,
                    spreadRadius: 0,
                  ),
                ]
              : const [],
        ),
        child: Row(
          children: [
            Icon(
              featherIconForAssetPath(svgPath),
              color: onTap != null ? kPrimaryColor : kGrey,
              size: 20,
            ),
            const SizedBox(width: kSizedBoxW12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.urbanist(
                      fontWeight: FontWeight.w600,
                      fontSize: kFontSize14,
                      color: onTap != null ? kBlack : kGrey,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: GoogleFonts.urbanist(
                        fontSize: kFontSize12,
                        color: kGrey,
                      ),
                    ),
                ],
              ),
            ),
            trailing ??
                Icon(
                  FeatherIcons.chevronRight,
                  color: onTap != null ? kGrey : kGrey.withValues(alpha: 0.5),
                  size: 18,
                ),
          ],
        ),
      ),
    );
  }
}

class CardContainer extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? color;
  final Color? borderColor;
  final double? borderWidth;
  final BorderRadius? borderRadius;
  final List<BoxShadow>? boxShadow;
  final Clip clipBehavior;

  const CardContainer({
    super.key,
    required this.child,
    this.padding = kPaddingAll20,
    this.margin,
    this.color,
    this.borderColor,
    this.borderWidth,
    this.borderRadius,
    this.boxShadow,
    this.clipBehavior = Clip.none,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(AppDimens.radius);
    return Container(
      margin: margin,
      padding: padding,
      clipBehavior: clipBehavior,
      decoration: BoxDecoration(
        color: color ?? AppColors.surface,
        borderRadius: radius,
        border: Border.all(
          color: borderColor ?? AppColors.border,
          width: borderWidth ?? AppDimens.borderWidth,
        ),
        boxShadow: boxShadow ??
            [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.025),
                offset: const Offset(0, 1),
                blurRadius: 4,
                spreadRadius: 0,
              ),
            ],
      ),
      child: child,
    );
  }
}

class CustomAlertDialog extends StatelessWidget {
  final Widget title;
  final Widget content;
  final List<Widget> actions;

  const CustomAlertDialog({
    super.key,
    required this.title,
    required this.content,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: kWhite,
      shape: RoundedRectangleBorder(
        borderRadius: kRadius16,
      ),
      title: title,
      content: content,
      actions: actions,
    );
  }
}

class CustomDatePicker extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;

  const CustomDatePicker({
    super.key,
    required this.controller,
    required this.hintText,
  });

  @override
  Widget build(BuildContext context) {
    return CustomTextField(
      controller: controller,
      hintText: hintText,
      readOnly: true,
      onTap: () async {
        DateTime? pickedDate = await showDatePicker(
          context: context,
          initialDate: DateTime.now(),
          firstDate: DateTime(1900),
          lastDate: DateTime.now(),
          builder: (context, child) {
            return Theme(
              data: Theme.of(context).copyWith(
                colorScheme: const ColorScheme.light(
                  primary: kPrimaryColor, // header background color
                  onPrimary: kWhite, // header text color
                  onSurface: kBlack, // body text color
                ),
                textButtonTheme: TextButtonThemeData(
                  style: TextButton.styleFrom(
                    foregroundColor: kPrimaryColor, // button text color
                  ),
                ),
                dialogTheme: DialogThemeData(backgroundColor: kWhite),
              ),
              child: child!,
            );
          },
        );
        if (pickedDate != null) {
          controller.text = pickedDate.toIso8601String().split('T')[0];
        }
      },
    );
  }
}

/// Circular Refresh Indicator Widget
/// A reusable pull-to-refresh widget with a modern, premium design
/// that matches the app's design system.
class CustomRefreshIndicator extends StatelessWidget {
  final Future<void> Function() onRefresh;
  final Widget child;
  final Color? color;
  final Color? backgroundColor;
  final double strokeWidth;
  final double displacement;

  const CustomRefreshIndicator({
    super.key,
    required this.onRefresh,
    required this.child,
    this.color,
    this.backgroundColor,
    this.strokeWidth = 3.0,
    this.displacement = 40.0,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: color ?? kPrimaryColor,
      backgroundColor: backgroundColor ?? kWhite,
      strokeWidth: strokeWidth,
      displacement: displacement,
      // Modern elevation and styling
      edgeOffset: 10.0,
      child: child,
    );
  }
}

/// Alias for [CustomLoadingIndicator] kept for backwards compatibility.
class CustomLoadingSpinner extends StatelessWidget {
  final Color? color;
  final double? size;
  final double? strokeWidth;
  final Color? backgroundColor;

  const CustomLoadingSpinner({
    super.key,
    this.color,
    this.size,
    this.strokeWidth,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return CustomLoadingIndicator(
      size: size ?? 28.0,
      strokeWidth: strokeWidth ?? 2.8,
      color: color,
      backgroundColor: backgroundColor,
    );
  }
}

// --- Custom Bottom Sheet Widget ---
/// A reusable bottom sheet widget with consistent styling
/// Follows the design pattern from signup_screen.dart
class CustomBottomSheet extends StatelessWidget {
  final Widget child;
  final double initialChildSize;
  final double maxChildSize;
  final double minChildSize;
  final bool expand;
  final bool showDragHandle;

  const CustomBottomSheet({
    super.key,
    required this.child,
    this.initialChildSize = 0.6,
    this.maxChildSize = 0.9,
    this.minChildSize = 0.3,
    this.expand = false,
    this.showDragHandle = true,
  });

  /// Helper method to show the bottom sheet
  static Future<T?> show<T>({
    required BuildContext context,
    required Widget child,
    double initialChildSize = 0.6,
    double maxChildSize = 0.9,
    double minChildSize = 0.3,
    bool expand = false,
    bool showDragHandle = true,
    bool isDismissible = true,
    bool enableDrag = true,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
        ),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: initialChildSize,
        maxChildSize: maxChildSize,
        minChildSize: minChildSize,
        expand: expand,
        builder: (context, scrollController) {
          return CustomBottomSheet(
            initialChildSize: initialChildSize,
            maxChildSize: maxChildSize,
            minChildSize: minChildSize,
            expand: expand,
            showDragHandle: showDragHandle,
            child: _BottomSheetContent(
              scrollController: scrollController,
              showDragHandle: showDragHandle,
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return child;
  }
}

class _BottomSheetContent extends StatelessWidget {
  final ScrollController scrollController;
  final bool showDragHandle;
  final Widget child;

  const _BottomSheetContent({
    required this.scrollController,
    required this.showDragHandle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: kWhite,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
        ),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: kSizedBoxW16,
        vertical: kSizedBoxH0,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDragHandle)
            Center(
              child: Container(
                width: 40,
                height: 5,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: kGrey.shade300,
                  borderRadius: kRadius10,
                ),
              ),
            ),
          Flexible(
            child: ListView(
              controller: scrollController,
              shrinkWrap: true,
              children: [child],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// NEW REUSABLE WIDGETS FOR UI REFACTORING
// ============================================================================

/// 1. SectionCard - Reusable card with shadow and padding
/// Used for displaying content sections with consistent styling
class SectionCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? backgroundColor;
  final BorderRadius? borderRadius;
  final List<BoxShadow>? boxShadow;

  const SectionCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.backgroundColor,
    this.borderRadius,
    this.boxShadow,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: padding ?? const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.surface,
        borderRadius: borderRadius ?? BorderRadius.circular(AppDimens.radius),
        border: Border.all(
          color: AppColors.border,
          width: AppDimens.borderWidth,
        ),
        boxShadow: boxShadow,
      ),
      child: child,
    );
  }
}

/// 2. ListItemCard - Standard list item container
/// Used for list items with consistent spacing and styling
class ListItemCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? backgroundColor;

  const ListItemCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding,
    this.margin,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final container = Container(
      margin: margin ?? const EdgeInsets.only(bottom: 12),
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimens.radius),
        border: Border.all(
          color: AppColors.border,
          width: AppDimens.borderWidth,
        ),
      ),
      child: child,
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimens.radius),
        child: container,
      );
    }

    return container;
  }
}

/// 3. CircularIconButton - Circular button with hairline border
class CircularIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final Color? backgroundColor;
  final Color? iconColor;
  final double? iconSize;
  final double? elevation;
  final double? padding;

  const CircularIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.backgroundColor,
    this.iconColor,
    this.iconSize,
    this.elevation,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor ?? AppColors.surface,
      shape: const CircleBorder(
        side: BorderSide(
          color: AppColors.border,
          width: AppDimens.borderWidth,
        ),
      ),
      elevation: 0,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Padding(
          padding: EdgeInsets.all(padding ?? 7),
          child: Icon(
            icon,
            color: iconColor ?? AppColors.primary,
            size: iconSize ?? 18,
          ),
        ),
      ),
    );
  }
}

/// 4. SectionHeader - Section title with consistent styling
/// Used for section headers throughout the app
class SectionHeader extends StatelessWidget {
  final String title;
  final EdgeInsetsGeometry? padding;
  final TextStyle? textStyle;
  final Widget? trailing;

  const SectionHeader({
    super.key,
    required this.title,
    this.padding,
    this.textStyle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? const EdgeInsets.only(left: 4, bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title.toUpperCase(),
            style: textStyle ??
                AppTextStyles.caption.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.7,
                ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// 5. ProfileAvatarWithBadge - Avatar with edit/camera badge
/// Used for profile pictures with edit functionality
class ProfileAvatarWithBadge extends StatelessWidget {
  final ImageProvider imageProvider;
  final double radius;
  final VoidCallback? onBadgeTap;
  final IconData? badgeIcon;
  final Color? badgeColor;

  const ProfileAvatarWithBadge({
    super.key,
    required this.imageProvider,
    this.radius = kRadius35,
    this.onBadgeTap,
    this.badgeIcon,
    this.badgeColor,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        CircleAvatar(
          radius: radius,
          backgroundImage: imageProvider,
          backgroundColor: kGrey100,
        ),
        if (onBadgeTap != null)
          Positioned(
            bottom: kBottomNeg5,
            right: kRightNeg5,
            child: GestureDetector(
              onTap: onBadgeTap,
              child: Container(
                padding: kPaddingAll4,
                decoration: BoxDecoration(
                  color: badgeColor ?? kPrimaryColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  badgeIcon ?? Icons.camera_alt,
                  color: kWhite,
                  size: kIconSize16,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// 6. AvatarWithStatus - Avatar with online/offline indicator
/// Used for user/agent avatars with status
class AvatarWithStatus extends StatelessWidget {
  final ImageProvider imageProvider;
  final bool isOnline;
  final double radius;
  final double statusSize;

  const AvatarWithStatus({
    super.key,
    required this.imageProvider,
    required this.isOnline,
    this.radius = 20,
    this.statusSize = 12,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        CircleAvatar(
          radius: radius,
          backgroundImage: imageProvider,
          backgroundColor: kGrey100,
        ),
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: statusSize,
            height: statusSize,
            decoration: BoxDecoration(
              color: isOnline ? kGreen : kGrey,
              shape: BoxShape.circle,
              border: Border.all(color: kWhite, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}

/// 7. CustomDivider - Styled divider with spacing
/// Used for separating content sections
class CustomDivider extends StatelessWidget {
  final double? height;
  final double? thickness;
  final Color? color;
  final EdgeInsetsGeometry? margin;

  const CustomDivider({
    super.key,
    this.height,
    this.thickness,
    this.color,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: thickness ?? 1,
      color: color ?? kGrey300,
      margin: margin ?? const EdgeInsets.symmetric(vertical: 8),
    );
  }
}

/// 8. StatusChip - Colored chip for status/tags
/// Used for displaying status badges and tags
class StatusChip extends StatelessWidget {
  final String label;
  final Color? backgroundColor;
  final Color? textColor;
  final IconData? icon;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;

  const StatusChip({
    super.key,
    required this.label,
    this.backgroundColor,
    this.textColor,
    this.icon,
    this.padding,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding ?? const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.primaryLight,
        borderRadius: borderRadius ?? BorderRadius.circular(AppDimens.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 12,
              color: textColor ?? AppColors.primary,
            ),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              fontWeight: FontWeight.w700,
              color: textColor ?? AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

/// 9. SettingsListTile - Consistent settings list item
class SettingsListTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Color? iconColor;
  final Color? iconBackgroundColor;

  const SettingsListTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.trailing,
    this.iconColor,
    this.iconBackgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconBackgroundColor ?? AppColors.primaryLight,
          borderRadius: BorderRadius.circular(AppDimens.radiusSmall),
        ),
        child: Icon(
          icon,
          color: iconColor ?? AppColors.primary,
          size: 20,
        ),
      ),
      title: Text(
        title,
        style: AppTextStyles.bodyLarge.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle!,
              style: AppTextStyles.bodySmall,
            )
          : null,
      trailing: trailing ??
          const Icon(
            FeatherIcons.chevronRight,
            color: AppColors.textMuted,
          ),
      onTap: onTap,
    );
  }
}

/// 10. InfoRow - Icon + text row pattern
class InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? iconColor;
  final Color? textColor;
  final double? iconSize;
  final double? spacing;
  final TextStyle? textStyle;
  final MainAxisAlignment? mainAxisAlignment;

  const InfoRow({
    super.key,
    required this.icon,
    required this.text,
    this.iconColor,
    this.textColor,
    this.iconSize,
    this.spacing,
    this.textStyle,
    this.mainAxisAlignment,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: mainAxisAlignment ?? MainAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: iconSize ?? 15,
          color: iconColor ?? AppColors.textMuted,
        ),
        SizedBox(width: spacing ?? 5),
        Flexible(
          child: Text(
            text,
            style: textStyle ??
                AppTextStyles.bodySmall.copyWith(
                  color: textColor ?? AppColors.textSecondary,
                ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// Modern flat fintech ledger row for deposits, payouts, and wallet fees.
class TransactionListItem extends StatelessWidget {
  final dynamic transaction;
  final VoidCallback? onTap;

  const TransactionListItem({
    super.key,
    required this.transaction,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isIncoming = transaction.type.toString().contains('incoming');
    final status = transaction.status?.toString().toLowerCase() ?? 'success';
    final statusColor = _getStatusColor(status);

    final Color accentColor = isIncoming ? AppColors.success : AppColors.danger;
    final Color iconWellColor =
        isIncoming ? AppColors.successLight : AppColors.surfaceSubtle;
    final Color iconColor =
        isIncoming ? AppColors.success : AppColors.textSecondary;
    final String? reference = _tryReadReference(transaction);
    final String dateText = transaction.date?.toString() ?? '';
    final String subtitleText = (reference != null && reference.isNotEmpty)
        ? '$dateText · #$reference'
        : dateText;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconWellColor,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.border,
                    width: AppDimens.borderWidth,
                  ),
                ),
                child: Icon(
                  isIncoming
                      ? FeatherIcons.arrowDownLeft
                      : FeatherIcons.arrowUpRight,
                  color: iconColor,
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transaction.title?.toString() ?? 'Transaction',
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitleText.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitleText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        '${isIncoming ? '+' : '-'}${NumberFormat.currency(symbol: nairaSymbol, decimalDigits: 2).format(transaction.amount)}',
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color:
                              isIncoming ? accentColor : AppColors.textPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.1),
                        borderRadius:
                            BorderRadius.circular(AppDimens.radiusPill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: statusColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _getStatusLabel(status),
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                FeatherIcons.chevronRight,
                size: 14,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _tryReadReference(dynamic tx) {
    try {
      final ref = tx.reference?.toString().trim();
      if (ref == null || ref.isEmpty) return null;
      return ref.length > 10 ? ref.substring(ref.length - 8) : ref;
    } catch (_) {
      return null;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'success':
      case 'completed':
        return AppColors.success;
      case 'pending':
      case 'processing':
        return AppColors.warning;
      case 'failed':
      case 'cancelled':
        return AppColors.danger;
      default:
        return AppColors.textMuted;
    }
  }

  String _getStatusLabel(String status) {
    switch (status) {
      case 'success':
      case 'completed':
        return 'Completed';
      case 'pending':
        return 'Pending';
      case 'processing':
        return 'Processing';
      case 'failed':
        return 'Failed';
      case 'cancelled':
        return 'Cancelled';
      default:
        return status.isNotEmpty
            ? status[0].toUpperCase() + status.substring(1)
            : 'Unknown';
    }
  }
}

class EmptyStateWidget extends StatelessWidget {
  final String message;
  final IconData icon;
  final Widget? iconWidget;

  const EmptyStateWidget({
    super.key,
    this.message = 'No conversations found.',
    this.icon = Icons.search,
    this.iconWidget,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.border,
                  width: AppDimens.borderWidth,
                ),
              ),
              padding: const EdgeInsets.all(20),
              child: iconWidget ??
                  Icon(
                    icon,
                    size: 40,
                    color: AppColors.primary,
                  ),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: AppTextStyles.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Helper method to resolve image URLs consistently across the app
String getResolvedImageUrl(String? path, {bool isProperty = false}) {
  return AppFormatters.resolveStorageUrl(path, isProperty: isProperty);
}

/// Helper to get an image provider (Network or Asset) safely.
ImageProvider getResolvedImageProvider(String? path,
    {bool isProperty = false}) {
  if (FullScreenImageViewer.isPlaceholder(path)) {
    return AssetImage(
      isProperty
          ? 'assets/images/property_skeleton.jpg'
          : 'assets/images/default_profile.jpg',
    );
  }

  final trimmed = path!.trim();
  if (trimmed.startsWith('assets/')) {
    return AssetImage(trimmed);
  }

  final resolved = getResolvedImageUrl(trimmed, isProperty: isProperty);
  if (resolved.startsWith('http://') || resolved.startsWith('https://')) {
    return NetworkImage(resolved);
  }

  return AssetImage(
    isProperty
        ? 'assets/images/property_skeleton.jpg'
        : 'assets/images/default_profile.jpg',
  );
}
