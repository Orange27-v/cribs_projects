import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/screens/withdrawal/widgets/bank_search_modal.dart';
import 'package:cribs_agents/services/withdrawal_service.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AddBankView extends StatelessWidget {
  final List<Bank> banks;
  final bool isLoadingBanks;
  final Bank? selectedBank;
  final ValueChanged<Bank?> onBankChanged;
  final TextEditingController accountNumberController;
  final ValueChanged<String> onAccountNumberChanged;
  final bool isVerifying;
  final String? verifiedAccountName;
  final String? verificationError;
  final VoidCallback? onRetryVerify;
  final bool isSavingBank;
  final VoidCallback? onSave;
  final VoidCallback onBack;

  const AddBankView({
    super.key,
    required this.banks,
    this.isLoadingBanks = false,
    required this.selectedBank,
    required this.onBankChanged,
    required this.accountNumberController,
    required this.onAccountNumberChanged,
    required this.isVerifying,
    required this.verifiedAccountName,
    this.verificationError,
    this.onRetryVerify,
    required this.isSavingBank,
    required this.onSave,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: AppDimens.horizontalPadding(context),
        vertical: 20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppDimens.radius),
              border: Border.all(
                color: AppColors.border,
                width: AppDimens.borderWidth,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Select Bank',
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: isLoadingBanks
                      ? null
                      : () {
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (context) => BankSearchModal(
                              banks: banks,
                              onSelect: onBankChanged,
                            ),
                          );
                        },
                  borderRadius: BorderRadius.circular(AppDimens.radiusSmall),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius:
                          BorderRadius.circular(AppDimens.radiusSmall),
                      border: Border.all(
                        color: AppColors.border,
                        width: AppDimens.borderWidth,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          FeatherIcons.briefcase,
                          size: 18,
                          color: selectedBank != null
                              ? AppColors.primary
                              : AppColors.textMuted,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            isLoadingBanks
                                ? 'Loading banks...'
                                : (selectedBank?.name ?? 'Choose your bank'),
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: selectedBank != null
                                  ? AppColors.textPrimary
                                  : AppColors.textMuted,
                            ),
                          ),
                        ),
                        if (isLoadingBanks)
                          const CustomLoadingIndicator(size: 16, strokeWidth: 2)
                        else
                          const Icon(
                            FeatherIcons.chevronDown,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppDimens.radius),
              border: Border.all(
                color: AppColors.border,
                width: AppDimens.borderWidth,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Account Number',
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: accountNumberController,
                  enabled: selectedBank != null,
                  keyboardType: TextInputType.number,
                  maxLength: 10,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  style: AppTextStyles.bodyLarge.copyWith(
                    fontWeight: FontWeight.w500,
                    letterSpacing: 1.2,
                    color: selectedBank != null
                        ? AppColors.textPrimary
                        : AppColors.textMuted,
                  ),
                  decoration: InputDecoration(
                    hintText: selectedBank != null
                        ? '0000000000'
                        : 'Select bank first',
                    hintStyle: AppTextStyles.bodyLarge.copyWith(
                      color: AppColors.textMuted,
                      letterSpacing: 1.2,
                    ),
                    counterText: '',
                    filled: true,
                    fillColor: selectedBank != null
                        ? AppColors.surfaceMuted
                        : AppColors.surfaceMuted.withValues(alpha: 0.6),
                    border: OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(AppDimens.radiusSmall),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(AppDimens.radiusSmall),
                      borderSide: const BorderSide(
                        color: AppColors.border,
                        width: AppDimens.borderWidth,
                      ),
                    ),
                    disabledBorder: OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(AppDimens.radiusSmall),
                      borderSide: const BorderSide(
                        color: AppColors.border,
                        width: AppDimens.borderWidth,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(AppDimens.radiusSmall),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 1.5,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    prefixIcon: Icon(
                      FeatherIcons.hash,
                      size: 16,
                      color: selectedBank == null
                          ? AppColors.textMuted
                          : (accountNumberController.text.length == 10
                              ? AppColors.primary
                              : AppColors.textMuted),
                    ),
                  ),
                  onChanged: onAccountNumberChanged,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      FeatherIcons.info,
                      size: 12,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Enter your 10-digit account number to verify automatically',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (isVerifying)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppDimens.radius),
                border: Border.all(
                  color: AppColors.border,
                  width: AppDimens.borderWidth,
                ),
              ),
              child: Row(
                children: [
                  const CustomLoadingIndicator(size: 22, strokeWidth: 2.2),
                  const SizedBox(width: 14),
                  Text(
                    'Verifying account details...',
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            )
          else if (verificationError != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.dangerLight,
                borderRadius: BorderRadius.circular(AppDimens.radius),
                border: Border.all(
                  color: AppColors.danger.withValues(alpha: 0.3),
                  width: AppDimens.borderWidth,
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    FeatherIcons.alertCircle,
                    color: AppColors.danger,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      verificationError!,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.danger,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (onRetryVerify != null)
                    TextButton(
                      onPressed: onRetryVerify,
                      child: const Text('Retry'),
                    ),
                ],
              ),
            )
          else if (verifiedAccountName != null)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppDimens.radius),
                border: Border.all(color: AppColors.success, width: 1.2),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.successLight,
                      borderRadius:
                          BorderRadius.circular(AppDimens.radiusSmall),
                    ),
                    child: const Icon(
                      FeatherIcons.checkCircle,
                      color: AppColors.success,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              FeatherIcons.check,
                              size: 13,
                              color: AppColors.success,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Account Verified',
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.success,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          verifiedAccountName!,
                          style: AppTextStyles.h4.copyWith(
                            fontSize: 15.5,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 28),
          PrimaryButton(
            text: 'Save Bank Account',
            onPressed: onSave,
            isLoading: isSavingBank,
          ),
        ],
      ),
    );
  }
}
