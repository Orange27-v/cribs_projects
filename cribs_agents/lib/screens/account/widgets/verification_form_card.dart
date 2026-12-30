import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/widgets/settings_kit.dart';
import 'package:cribs_agents/widgets/status_badge.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

/// Shared header intro row used inside BVN, NIN, and vNIN verification cards.
class VerificationIntroHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const VerificationIntroHeader({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconTile(icon: icon),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTextStyles.h4.copyWith(fontSize: 15.5),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Shared Sendalli-styled optional gender dropdown for KYC verification forms.
class VerificationGenderDropdown extends StatelessWidget {
  final String? value;
  final ValueChanged<String?> onChanged;

  const VerificationGenderDropdown({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      hint: Text(
        'Select Gender',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textMuted),
      ),
      items: const ['Male', 'Female']
          .map(
            (item) => DropdownMenuItem<String>(
              value: item,
              child: Text(
                item,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyLarge,
              ),
            ),
          )
          .toList(),
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: 'Gender (Optional)',
        labelStyle: AppTextStyles.bodyMedium,
        filled: true,
        fillColor: AppColors.surface,
        prefixIcon: const Icon(
          FeatherIcons.users,
          size: 18,
          color: AppColors.textSecondary,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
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
            width: AppDimens.borderWidthMedium,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimens.radius),
          borderSide: const BorderSide(
            color: AppColors.primary,
            width: AppDimens.borderWidthThick,
          ),
        ),
      ),
    );
  }
}

/// Unified KYC verification status result card shared by BVN, NIN, and vNIN screens.
class VerificationResultCard extends StatelessWidget {
  final IconData icon;
  final Color statusColor;
  final String title;
  final String badgeText;
  final String message;
  final bool showRetry;
  final bool showDone;
  final VoidCallback? onRetry;

  const VerificationResultCard({
    super.key,
    required this.icon,
    required this.statusColor,
    required this.title,
    required this.badgeText,
    required this.message,
    this.showRetry = false,
    this.showDone = false,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return CardContainer(
      padding: const EdgeInsets.all(20),
      borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 34, color: statusColor),
          ),
          const SizedBox(height: 16),
          StatusBadge(
            text: badgeText,
            color: statusColor,
            icon: icon,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.h3.copyWith(fontSize: 18),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          if (showRetry || showDone) const SizedBox(height: 22),
          if (showRetry && onRetry != null)
            PrimaryButton(
              text: 'Retry Verification',
              onPressed: onRetry,
            ),
          if (showDone)
            PrimaryButton(
              text: 'Done',
              onPressed: () => Navigator.of(context).pop(),
            ),
        ],
      ),
    );
  }
}
