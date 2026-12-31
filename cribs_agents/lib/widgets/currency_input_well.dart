import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Groups integer digits with commas while permitting up to 2 decimal digits.
class NeloDecimalFormatter extends TextInputFormatter {
  static final _intFormat = NumberFormat.decimalPattern();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final cleaned = newValue.text.replaceAll(',', '');
    if (cleaned.isEmpty) {
      return const TextEditingValue(text: '');
    }

    if (!RegExp(r'^\d*\.?\d{0,2}$').hasMatch(cleaned)) {
      return oldValue;
    }

    final parts = cleaned.split('.');
    final intDigits = parts[0];
    if (intDigits.length > 10) {
      return oldValue;
    }
    final formattedInt = intDigits.isEmpty
        ? '0'
        : _intFormat.format(int.parse(intDigits));

    final formatted =
        parts.length > 1 ? '$formattedInt.${parts[1]}' : formattedInt;

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Nelo signature amount panel sitting cleanly on the page canvas:
/// centered label, small raised ₦ beside an intrinsic large numeral field,
/// balance/rate subtitle, and single helper/error line.
class NeloAmountPanel extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? subtitle;
  final String? helperText;
  final bool hasError;
  final bool autofocus;
  final ValueChanged<String>? onChanged;

  const NeloAmountPanel({
    super.key,
    required this.controller,
    this.label = 'Enter amount',
    this.subtitle,
    this.helperText,
    this.hasError = false,
    this.autofocus = false,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isEmpty = controller.text.trim().isEmpty;
    final symbolColor = hasError
        ? AppColors.danger
        : AppColors.textPrimary.withValues(alpha: isEmpty ? 0.32 : 0.68);
    final figureColor = hasError ? AppColors.danger : AppColors.textPrimary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 16),
      child: Column(
        children: [
          Text(
            label,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '₦',
                  style: AppTextStyles.h2.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: symbolColor,
                  ),
                ),
              ),
              const SizedBox(width: 2),
              Flexible(
                child: IntrinsicWidth(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 32),
                    child: TextFormField(
                      controller: controller,
                      autofocus: autofocus,
                      onChanged: onChanged,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [NeloDecimalFormatter()],
                      textAlign: TextAlign.left,
                      cursorColor: AppColors.primary,
                      style: AppTextStyles.displayLarge.copyWith(
                        fontSize: 36,
                        fontWeight: FontWeight.w700,
                        height: 1.05,
                        letterSpacing: -0.6,
                        color: figureColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      decoration: InputDecoration(
                        hintText: '0',
                        hintStyle: AppTextStyles.displayLarge.copyWith(
                          fontSize: 36,
                          fontWeight: FontWeight.w700,
                          height: 1.05,
                          letterSpacing: -0.6,
                          color: AppColors.textPrimary.withValues(alpha: 0.22),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                        filled: false,
                        fillColor: Colors.transparent,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
          if (helperText != null && helperText!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              helperText!,
              textAlign: TextAlign.center,
              style: AppTextStyles.caption.copyWith(
                fontSize: 12,
                color: hasError
                    ? AppColors.danger
                    : AppColors.textSecondary.withValues(alpha: 0.8),
                fontWeight: hasError ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class NeloPresetOption {
  final String label;
  final VoidCallback onTap;
  final bool selected;
  final bool emphasised;

  const NeloPresetOption({
    required this.label,
    required this.onTap,
    this.selected = false,
    this.emphasised = false,
  });
}

/// Nelo 3-column preset grid with clean surface tiles and emphasised primary highlights.
class NeloPresetGrid extends StatelessWidget {
  final List<NeloPresetOption> options;

  const NeloPresetGrid({
    super.key,
    required this.options,
  });

  @override
  Widget build(BuildContext context) {
    if (options.isEmpty) return const SizedBox.shrink();

    return GridView.count(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 3,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 2.55,
      children: options.map((opt) {
        final highlight = opt.selected || opt.emphasised;
        return Material(
          color: highlight ? AppColors.primaryLight : AppColors.surface,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: opt.onTap,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: highlight
                      ? AppColors.primary.withValues(alpha: 0.45)
                      : AppColors.border,
                  width: opt.selected ? 1.2 : AppDimens.borderWidth,
                ),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  opt.label,
                  maxLines: 1,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                    color: highlight
                        ? AppColors.primary
                        : AppColors.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
