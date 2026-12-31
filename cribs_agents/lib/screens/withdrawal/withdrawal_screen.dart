import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/provider/agent_provider.dart';
import 'package:cribs_agents/screens/account/account_verification.dart';
import 'package:cribs_agents/services/wallet_service.dart';
import 'package:cribs_agents/services/withdrawal_service.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

// Widgets
import 'widgets/add_bank_view.dart';
import 'widgets/balance_card.dart';
import 'widgets/bank_account_list.dart';
import 'widgets/info_card.dart';
import 'widgets/withdraw_button.dart';
import 'widgets/withdrawal_amount_input.dart';

class WithdrawScreen extends StatefulWidget {
  final WalletService? walletService;
  final WithdrawalService? withdrawalService;

  const WithdrawScreen({
    super.key,
    this.walletService,
    this.withdrawalService,
  });

  @override
  State<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends State<WithdrawScreen>
    with SingleTickerProviderStateMixin {
  static const double _maxWithdrawal = 10000000.0;
  late final WalletService _walletService;
  late final WithdrawalService _withdrawalService;
  final TextEditingController _amountController = TextEditingController();

  // State
  bool _isLoading = true;
  bool _isWithdrawing = false;
  String? _errorMessage;
  double _platformFee = 0.0;
  bool _isVerified = false;
  int _currentStep = 0; // 0: Bank Selection, 1: Amount Input
  double _amount = 0.0;

  // Wallet data
  double _availableBalance = 0.0;
  double _pendingBalance = 0.0;

  // Bank accounts
  List<BankAccount> _bankAccounts = [];
  BankAccount? _selectedAccount;

  // Add bank flow
  bool _showAddBankFlow = false;
  bool _isLoadingBanks = false;
  List<Bank> _banks = [];
  Bank? _selectedBank;
  final TextEditingController _accountNumberController =
      TextEditingController();
  String? _verifiedAccountName;
  String? _verificationError;
  bool _isVerifying = false;
  bool _isSavingBank = false;

  // Animation
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _walletService = widget.walletService ?? WalletService();
    _withdrawalService = widget.withdrawalService ?? WithdrawalService();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
    _amountController.addListener(_onAmountChanged);
    _loadData();
  }

  @override
  void dispose() {
    _amountController.removeListener(_onAmountChanged);
    _amountController.dispose();
    _accountNumberController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void _onAmountChanged() {
    final text = _amountController.text.replaceAll(',', '');
    setState(() {
      _amount = double.tryParse(text) ?? 0.0;
    });
  }

  Future<void> _loadData({int? preferredAccountId}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        _walletService.getWallet(),
        _withdrawalService.getBankAccounts(),
        _walletService.getPlatformFee(),
      ]);

      if (!mounted) return;

      final walletResult = results[0] as Map<String, dynamic>;
      final bankResult = results[1] as Map<String, dynamic>;
      final feeResult = results[2] as double;

      setState(() {
        _isLoading = false;
        _platformFee = feeResult;

        if (walletResult['success'] == true) {
          final wallet = walletResult['wallet'];
          final rawAvail =
              wallet?['available_balance'] ?? wallet?['balance'] ?? 0;
          final rawPending = wallet?['pending_balance'] ?? 0;
          _availableBalance = double.tryParse(rawAvail.toString()) ?? 0.0;
          _pendingBalance = double.tryParse(rawPending.toString()) ?? 0.0;

          final agentData = walletResult['agent'];
          if (agentData != null) {
            _isVerified = (agentData['nin_verification'] == 1 ||
                    agentData['nin_verification'] == true) &&
                (agentData['bvn_verification'] == 1 ||
                    agentData['bvn_verification'] == true);
          } else {
            try {
              final agentProvider =
                  Provider.of<AgentProvider>(context, listen: false);
              _isVerified = agentProvider.hasAgent &&
                  agentProvider.agent!.isNinVerified &&
                  agentProvider.agent!.isBvnVerified;
            } catch (_) {
              _isVerified = false;
            }
          }
        } else {
          _errorMessage = walletResult['message']?.toString();
        }

        if (bankResult['success'] == true) {
          _bankAccounts = bankResult['bank_accounts'] as List<BankAccount>;
          if (_bankAccounts.isEmpty) {
            _selectedAccount = null;
          } else if (preferredAccountId != null) {
            _selectedAccount = _bankAccounts.firstWhere(
              (a) => a.id == preferredAccountId,
              orElse: () => _bankAccounts.first,
            );
          } else {
            final currentId = _selectedAccount?.id;
            _selectedAccount = _bankAccounts.firstWhere(
              (a) => currentId != null ? a.id == currentId : a.isDefault,
              orElse: () => _bankAccounts.firstWhere(
                (a) => a.isDefault,
                orElse: () => _bankAccounts.first,
              ),
            );
          }
        }
      });
      _animationController.forward();
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString();
        });
      }
    }
  }

  Future<void> _loadBanks() async {
    if (_banks.isNotEmpty) return;
    setState(() => _isLoadingBanks = true);
    final result = await _withdrawalService.getBanks();
    if (!mounted) return;
    setState(() {
      _isLoadingBanks = false;
      if (result['success'] == true) {
        _banks = result['banks'] as List<Bank>;
      } else {
        _showSnackBar(
          result['message']?.toString() ?? 'Failed to load banks',
          isError: true,
        );
      }
    });
  }

  Future<void> _verifyAccount() async {
    if (_selectedBank == null || _accountNumberController.text.length != 10) {
      _showSnackBar('Please select a bank and enter a 10-digit account number',
          isError: true);
      return;
    }

    setState(() {
      _isVerifying = true;
      _verifiedAccountName = null;
      _verificationError = null;
    });

    final result = await _withdrawalService.verifyBankAccount(
      accountNumber: _accountNumberController.text,
      bankCode: _selectedBank!.code,
    );

    if (!mounted) return;
    setState(() {
      _isVerifying = false;
      if (result['success'] == true) {
        _verifiedAccountName = result['account_name']?.toString();
        _verificationError = null;
      } else {
        _verificationError =
            result['message']?.toString() ?? 'Account verification failed';
      }
    });
  }

  Future<void> _saveBankAccount() async {
    if (_selectedBank == null || _verifiedAccountName == null) {
      return;
    }

    setState(() {
      _isSavingBank = true;
    });

    final result = await _withdrawalService.saveBankAccount(
      accountNumber: _accountNumberController.text,
      bankCode: _selectedBank!.code,
      bankName: _selectedBank!.name,
      accountName: _verifiedAccountName!,
    );

    if (!mounted) return;
    setState(() {
      _isSavingBank = false;
    });

    if (result['success'] == true) {
      final rawId = result['bank_account']?['id'];
      final savedId =
          rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
      _showSnackBar('Bank account saved successfully!', isError: false);
      _resetAddBankFlow();
      await _loadData(preferredAccountId: savedId);
      if (mounted && _selectedAccount != null) {
        setState(() => _currentStep = 1);
      }
    } else {
      _showSnackBar(
          result['message']?.toString() ?? 'Failed to save bank account',
          isError: true);
    }
  }

  Future<void> _deleteBankAccount(BankAccount account) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
        ),
        title: Text('Remove Bank Account?', style: AppTextStyles.h3),
        content: Text(
          'Remove ${account.bankName} (${account.accountNumber}) from your saved withdrawal accounts?',
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Remove',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final result = await _withdrawalService.deleteBankAccount(account.id);
    if (!mounted) return;

    if (result['success'] == true) {
      _showSnackBar('Bank account removed', isError: false);
      await _loadData();
    } else {
      _showSnackBar(
        result['message']?.toString() ?? 'Failed to remove bank account',
        isError: true,
      );
    }
  }

  void _resetAddBankFlow() {
    setState(() {
      _showAddBankFlow = false;
      _selectedBank = null;
      _accountNumberController.clear();
      _verifiedAccountName = null;
      _verificationError = null;
    });
  }

  bool get _canWithdraw =>
      _isVerified &&
      !_isWithdrawing &&
      _selectedAccount != null &&
      _amount <= _maxWithdrawal &&
      _amount <= _availableBalance &&
      (_amount - _platformFee) >= 1000.0;

  Future<void> _initiateWithdrawal() async {
    FocusScope.of(context).unfocus();
    if (_isWithdrawing) return;

    if (!_isVerified) {
      _showSnackBar('Please verify your NIN and BVN to complete withdrawal',
          isError: true);
      return;
    }

    if (_amount == 0 || (_amount - _platformFee) < 1000) {
      _showSnackBar(
          'Minimum withdrawal amount after fee must be at least ₦1,000',
          isError: true);
      return;
    }

    if (_amount > _maxWithdrawal) {
      _showSnackBar('Maximum withdrawal is ₦10,000,000 per transaction',
          isError: true);
      return;
    }

    if (_amount > _availableBalance) {
      _showSnackBar('Insufficient available balance', isError: true);
      return;
    }

    if (_selectedAccount == null) {
      _showSnackBar('Please select a bank account', isError: true);
      return;
    }

    final account = _selectedAccount!;
    var dialogSettled = false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  FeatherIcons.creditCard,
                  color: AppColors.primary,
                  size: 34,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Confirm Withdrawal',
                style: AppTextStyles.h3.copyWith(fontSize: 19),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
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
                      account.bankName,
                      style: AppTextStyles.h4.copyWith(fontSize: 13.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${account.accountName} • ${account.accountNumber}',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppDimens.radius),
                  border: Border.all(
                    color: AppColors.border,
                    width: AppDimens.borderWidth,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Requested Amount',
                          style: AppTextStyles.bodyMedium,
                        ),
                        Text(
                          _formatCurrency(_amount),
                          style: AppTextStyles.h4.copyWith(fontSize: 14),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Platform Fee',
                          style: AppTextStyles.bodyMedium,
                        ),
                        Text(
                          '- ${_formatCurrency(_platformFee)}',
                          style: AppTextStyles.h4.copyWith(
                            fontSize: 14,
                            color: AppColors.danger,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 22, color: AppColors.border),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "You'll Receive",
                          style: AppTextStyles.h4.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                        Text(
                          _formatCurrency(_amount - _platformFee),
                          style: AppTextStyles.h3.copyWith(
                            fontSize: 18,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        if (dialogSettled) return;
                        dialogSettled = true;
                        Navigator.pop(dialogContext, false);
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppDimens.radiusPill),
                        ),
                      ),
                      child: Text(
                        'Cancel',
                        style: AppTextStyles.button.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        if (dialogSettled) return;
                        dialogSettled = true;
                        Navigator.pop(dialogContext, true);
                      },
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.textInverse,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppDimens.radiusPill),
                        ),
                      ),
                      child: Text(
                        'Confirm',
                        style: AppTextStyles.button.copyWith(
                          color: AppColors.textInverse,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isWithdrawing = true;
    });

    final requestedAmount = _amount;
    final fallbackNetPayout = requestedAmount - _platformFee;
    final result = await _withdrawalService.withdraw(
      amount: requestedAmount,
      recipientId: account.id,
    );

    if (!mounted) return;
    setState(() {
      _isWithdrawing = false;
    });

    if (result['success'] == true) {
      final withdrawal = result['withdrawal'] as Map<String, dynamic>?;
      final reference = withdrawal?['reference']?.toString();
      final netPayout = double.tryParse(withdrawal?['net_amount']?.toString() ?? '') ??
          fallbackNetPayout;
      _amountController.clear();
      await _showWithdrawalSuccessDialog(
        netPayout: netPayout,
        account: account,
        reference: reference,
      );
      if (mounted) {
        Navigator.pop(context, true);
      }
    } else {
      _showSnackBar(
        result['message']?.toString() ?? 'Withdrawal failed',
        isError: true,
      );
      // Sync live server balance & fees after rejection/timeout to prevent stale retries.
      _loadData(preferredAccountId: account.id);
    }
  }

  Future<void> _showWithdrawalSuccessDialog({
    required double netPayout,
    required BankAccount account,
    String? reference,
  }) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: AppColors.successLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  FeatherIcons.checkCircle,
                  color: AppColors.success,
                  size: 36,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Withdrawal Initiated!',
                style: AppTextStyles.h3.copyWith(fontSize: 19),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                '${_formatCurrency(netPayout)} is on its way to ${account.bankName} (${account.accountNumber}).',
                style: AppTextStyles.bodyMedium,
                textAlign: TextAlign.center,
              ),
              if (reference != null && reference.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  'Ref: $reference',
                  style: AppTextStyles.caption,
                ),
              ],
              const SizedBox(height: 22),
              PrimaryButton(
                text: 'Done',
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? FeatherIcons.alertCircle : FeatherIcons.checkCircle,
              color: AppColors.textInverse,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textInverse,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: isError ? AppColors.danger : AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimens.radius),
        ),
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }

  String _formatCurrency(double amount) {
    return NumberFormat.currency(
      locale: 'en_NG',
      symbol: '₦',
      decimalDigits: 2,
    ).format(amount);
  }

  void _handleBack() {
    if (_isWithdrawing || _isSavingBank) return;
    if (_showAddBankFlow) {
      _resetAddBankFlow();
    } else if (_currentStep > 0) {
      setState(() {
        _currentStep--;
      });
    } else {
      Navigator.pop(context, false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleBack();
        }
      },
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppHeaderBar(
            title: 'Withdrawal Details',
            onBack: _handleBack,
          ),
          body: _isLoading
              ? const Center(child: CustomLoadingIndicator())
              : _errorMessage != null
                  ? _buildErrorState()
                  : _showAddBankFlow
                      ? AddBankView(
                          banks: _banks,
                          isLoadingBanks: _isLoadingBanks,
                          selectedBank: _selectedBank,
                          onBankChanged: (bank) {
                            setState(() {
                              _selectedBank = bank;
                              _verifiedAccountName = null;
                              _verificationError = null;
                            });
                            if (bank != null &&
                                _accountNumberController.text.length == 10) {
                              _verifyAccount();
                            }
                          },
                          accountNumberController: _accountNumberController,
                          onAccountNumberChanged: (value) {
                            if (value.length == 10 && _selectedBank != null) {
                              _verifyAccount();
                            } else {
                              setState(() {
                                _verifiedAccountName = null;
                                _verificationError = null;
                              });
                            }
                          },
                          isVerifying: _isVerifying,
                          verifiedAccountName: _verifiedAccountName,
                          verificationError: _verificationError,
                          onRetryVerify: _verifyAccount,
                          isSavingBank: _isSavingBank,
                          onSave:
                              _verifiedAccountName != null && !_isSavingBank
                                  ? _saveBankAccount
                                  : null,
                          onBack: _resetAddBankFlow,
                        )
                      : _buildCurrentStep(),
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: NetworkErrorWidget(
          errorMessage: _errorMessage,
          onRefresh: _loadData,
          title: 'Error Loading Wallet',
        ),
      ),
    );
  }

  Widget _buildVerificationBanner() {
    if (_isVerified) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.warningLight,
        borderRadius: BorderRadius.circular(AppDimens.radius),
        border: Border.all(
          color: AppColors.warning.withValues(alpha: 0.4),
          width: AppDimens.borderWidth,
        ),
      ),
      child: Row(
        children: [
          const Icon(
            FeatherIcons.shield,
            color: AppColors.warning,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Verify your NIN & BVN to unlock withdrawals.',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AccountVerificationScreen(),
                ),
              );
              if (mounted) _loadData();
            },
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Verify Now',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentStep() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: AppDimens.horizontalPadding(context),
                vertical: 20,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildVerificationBanner(),
                  BalanceCard(
                    availableBalance: _availableBalance,
                    pendingBalance: _pendingBalance,
                  ),
                  const SizedBox(height: 20),
                  if (_currentStep == 0)
                    _buildBankSelectionStep()
                  else
                    _buildAmountInputStep(),
                ],
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: AppDimens.horizontalPadding(context),
              vertical: 16,
            ),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(
                top: BorderSide(
                  color: AppColors.border,
                  width: AppDimens.borderWidth,
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: _currentStep == 0
                  ? PrimaryButton(
                      text: 'Proceed',
                      onPressed: _selectedAccount != null
                          ? () {
                              setState(() {
                                _currentStep = 1;
                              });
                            }
                          : null,
                    )
                  : WithdrawButton(
                      onPressed: _canWithdraw ? _initiateWithdrawal : null,
                      isWithdrawing: _isWithdrawing,
                      amount: _amount,
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBankSelectionStep() {
    return BankAccountList(
      bankAccounts: _bankAccounts,
      selectedAccount: _selectedAccount,
      onAccountSelected: (account) {
        setState(() {
          _selectedAccount = account;
        });
      },
      onAddAccount: () {
        _loadBanks();
        setState(() {
          _showAddBankFlow = true;
        });
      },
      onDeleteAccount: _deleteBankAccount,
    );
  }

  Widget _buildAmountInputStep() {
    final netReceivable = _amount > _platformFee ? _amount - _platformFee : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Selected Account Summary
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: AppColors.surfaceMuted,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  FeatherIcons.briefcase,
                  color: AppColors.textMuted,
                  size: 16,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _selectedAccount?.bankName ?? '',
                      style: AppTextStyles.h4.copyWith(fontSize: 13.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_selectedAccount?.accountName ?? ''} • ${_selectedAccount?.accountNumber ?? ''}',
                      style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _currentStep = 0;
                  });
                },
                style: TextButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'Change',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        WithdrawalAmountInput(
          controller: _amountController,
          availableBalance: _availableBalance,
          platformFee: _platformFee,
          currentAmount: _amount,
        ),
        const SizedBox(height: 20),

        if (_amount > 0) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(AppDimens.radius),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.2),
                width: AppDimens.borderWidth,
              ),
            ),
            child: Column(
              children: [
                _buildBreakdownRow(
                    'Withdrawal Amount', _formatCurrency(_amount)),
                const SizedBox(height: 12),
                _buildBreakdownRow(
                    'Platform Fee', '- ${_formatCurrency(_platformFee)}',
                    isNegative: true),
                const Divider(height: 24, color: AppColors.border),
                _buildBreakdownRow(
                  "You'll Receive",
                  _formatCurrency(netReceivable),
                  isTotal: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        const InfoCard(),
      ],
    );
  }

  Widget _buildBreakdownRow(String label, String value,
      {bool isNegative = false, bool isTotal = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTextStyles.bodyMedium.copyWith(
              fontSize: isTotal ? 14 : 13,
              fontWeight: isTotal ? FontWeight.w700 : FontWeight.w400,
              color: isTotal ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: AppTextStyles.bodyMedium.copyWith(
            fontSize: isTotal ? 14 : 13,
            fontWeight: isTotal ? FontWeight.w700 : FontWeight.w600,
            color: isNegative
                ? AppColors.danger
                : (isTotal ? AppColors.primary : AppColors.textPrimary),
          ),
        ),
      ],
    );
  }
}
