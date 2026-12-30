import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/services/withdrawal_service.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

/// Destination bank account selector with add and delete support.
class BankAccountList extends StatelessWidget {
  final List<BankAccount> bankAccounts;
  final BankAccount? selectedAccount;
  final Function(BankAccount) onAccountSelected;
  final VoidCallback onAddAccount;
  final Function(BankAccount)? onDeleteAccount;

  const BankAccountList({
    super.key,
    required this.bankAccounts,
    required this.selectedAccount,
    required this.onAccountSelected,
    required this.onAddAccount,
    this.onDeleteAccount,
  });

  @override
  Widget build(BuildContext context) {
    return CardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Destination Account',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.h4.copyWith(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: onAddAccount,
                borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        FeatherIcons.plus,
                        size: 14,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Add New',
                        style: AppTextStyles.caption.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (bankAccounts.isEmpty)
            _buildNoBankState()
          else
            ...bankAccounts.map((account) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _buildBankAccountTile(account),
                )),
        ],
      ),
    );
  }

  Widget _buildNoBankState() {
    return const Padding(
      padding: EdgeInsets.all(20),
      child: EmptyStateWidget(
        message:
            'No bank account added\nAdd a bank account to receive your funds',
        icon: FeatherIcons.briefcase,
      ),
    );
  }

  Widget _buildBankAccountTile(BankAccount account) {
    final isSelected = selectedAccount?.id == account.id;
    return InkWell(
      onTap: () => onAccountSelected(account),
      borderRadius: BorderRadius.circular(AppDimens.radius),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryLight : AppColors.surface,
          borderRadius: BorderRadius.circular(AppDimens.radius),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 1.5 : AppDimens.borderWidth,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary.withValues(alpha: 0.12)
                    : AppColors.surfaceMuted,
                shape: BoxShape.circle,
              ),
              child: Icon(
                FeatherIcons.briefcase,
                color: isSelected ? AppColors.primary : AppColors.textMuted,
                size: 16,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    account.bankName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.h4.copyWith(fontSize: 13.5),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          account.accountName,
                          style: AppTextStyles.caption.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text('•', style: AppTextStyles.caption),
                      ),
                      Text(
                        account.accountNumber,
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (onDeleteAccount != null)
              IconButton(
                tooltip: 'Remove account',
                onPressed: () => onDeleteAccount!(account),
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  FeatherIcons.trash2,
                  size: 15,
                  color: AppColors.textMuted,
                ),
              ),
            if (isSelected)
              Container(
                margin: const EdgeInsets.only(left: 4),
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  FeatherIcons.check,
                  color: AppColors.textInverse,
                  size: 10,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
