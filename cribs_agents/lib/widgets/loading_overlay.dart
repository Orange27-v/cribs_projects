import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/constants/app_colors.dart';
import 'widgets.dart';

/// Reusable full-screen blocking loading overlay widget.
class LoadingOverlay extends StatelessWidget {
  final String? message;
  final Color? backgroundColor;
  final Color? indicatorColor;
  final bool dismissible;
  final double? size;

  const LoadingOverlay({
    super.key,
    this.message,
    this.backgroundColor,
    this.indicatorColor,
    this.dismissible = false,
    this.size,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ModalBarrier(
          dismissible: dismissible,
          color: backgroundColor ?? Colors.black54,
        ),
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CustomLoadingSpinner(
                color: indicatorColor ?? AppColors.textInverse,
                size: size ?? 36.0,
                strokeWidth:
                    size != null ? (size! / 11).clamp(2.5, 4.0) : 3.0,
              ),
              if (message != null) ...[
                const SizedBox(height: 14),
                Text(
                  message!,
                  style: GoogleFonts.urbanist(
                    color: AppColors.textInverse,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Inline translucent loading overlay without ModalBarrier.
class SimpleLoadingOverlay extends StatelessWidget {
  final String? message;
  final Color? backgroundColor;
  final Color? indicatorColor;

  const SimpleLoadingOverlay({
    super.key,
    this.message,
    this.backgroundColor,
    this.indicatorColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: backgroundColor ?? Colors.black26,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomLoadingSpinner(
              color: indicatorColor ?? AppColors.primary,
              size: 32.0,
            ),
            if (message != null) ...[
              const SizedBox(height: 12),
              Text(
                message!,
                style: GoogleFonts.urbanist(
                  color: AppColors.textInverse,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Centered loading spinner without overlay backdrop.
class CenteredLoadingIndicator extends StatelessWidget {
  final Color? color;
  final String? message;

  const CenteredLoadingIndicator({
    super.key,
    this.color,
    this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomLoadingSpinner(
            color: color ?? AppColors.primary,
            size: 32.0,
          ),
          if (message != null) ...[
            const SizedBox(height: 12),
            Text(
              message!,
              style: GoogleFonts.urbanist(
                color: AppColors.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}
