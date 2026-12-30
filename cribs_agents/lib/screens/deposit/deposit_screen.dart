import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/screens/deposit/deposit_payment_webview.dart';
import 'package:cribs_agents/screens/deposit/widgets/deposit_amount_input.dart';
import 'package:cribs_agents/services/wallet_service.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

typedef DepositPaymentScreenBuilder = Widget Function(
  String authorizationUrl,
  String reference,
  double amount,
  double netCredit,
);

class DepositScreen extends StatelessWidget {
  final WalletService? walletService;
  final DepositPaymentScreenBuilder? paymentScreenBuilder;

  const DepositScreen({
    super.key,
    this.walletService,
    this.paymentScreenBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: const AppHeaderBar(title: 'Deposit'),
        body: DepositBody(
          walletService: walletService,
          paymentScreenBuilder: paymentScreenBuilder,
        ),
      ),
    );
  }
}

class DepositBody extends StatefulWidget {
  final WalletService? walletService;
  final DepositPaymentScreenBuilder? paymentScreenBuilder;

  const DepositBody({
    super.key,
    this.walletService,
    this.paymentScreenBuilder,
  });

  @override
  State<DepositBody> createState() => _DepositBodyState();
}

class _DepositBodyState extends State<DepositBody> {
  final TextEditingController _amountController = TextEditingController();
  late final WalletService _walletService;

  bool _isLoading = false;
  bool _isLoadingMeta = true;
  double _platformFee = 0.0;
  double? _currentBalance;
  double _amount = 0.0;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _walletService = widget.walletService ?? WalletService();
    _amountController.addListener(_onAmountChanged);
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    try {
      final results = await Future.wait([
        _walletService.getWallet(),
        _walletService.getPlatformFee(),
      ]);

      if (!mounted) return;

      final walletRes = results[0] as Map<String, dynamic>;
      final fee = results[1] as double;
      double? balance;
      if (walletRes['success'] == true) {
        final rawBalance = walletRes['wallet']?['available_balance'] ??
            walletRes['wallet']?['balance'];
        balance = double.tryParse(rawBalance?.toString() ?? '');
      }

      setState(() {
        _platformFee = fee;
        _currentBalance = balance;
        _isLoadingMeta = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingMeta = false);
      }
    }
  }

  void _onAmountChanged() {
    final text = _amountController.text.replaceAll(',', '').trim();
    setState(() {
      _amount = double.tryParse(text) ?? 0.0;
      if (_errorMessage != null) _errorMessage = null;
    });
  }

  double get _netCredit => _amount > _platformFee ? _amount - _platformFee : 0.0;
  bool get _canDeposit => !_isLoading && _netCredit >= 1000.0;

  String _formatCurrency(double value) {
    return NumberFormat.currency(
      locale: 'en_NG',
      symbol: '₦',
      decimalDigits: 2,
    ).format(value);
  }

  @override
  void dispose() {
    _amountController.removeListener(_onAmountChanged);
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _handleDeposit() async {
    FocusScope.of(context).unfocus();
    if (!_canDeposit) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await _walletService.initializeDeposit(_amount);

      if (!mounted) return;

      if (result['success'] == true) {
        final data = result['data'] as Map<String, dynamic>?;
        final authorizationUrl = data?['authorization_url']?.toString() ?? '';
        final reference = data?['reference']?.toString() ?? '';

        if (authorizationUrl.isEmpty || reference.isEmpty) {
          setState(() {
            _errorMessage = 'Invalid payment checkout response. Please retry.';
          });
          return;
        }

        final funded = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => widget.paymentScreenBuilder != null
                ? widget.paymentScreenBuilder!(
                    authorizationUrl,
                    reference,
                    _amount,
                    _netCredit,
                  )
                : DepositPaymentWebViewScreen(
                    authorizationUrl: authorizationUrl,
                    reference: reference,
                    amount: _amount,
                    netCredit: _netCredit,
                    walletService: _walletService,
                  ),
          ),
        );

        if (funded == true && mounted) {
          Navigator.of(context).pop(true);
        }
      } else {
        setState(() {
          _errorMessage =
              result['message']?.toString() ?? 'Failed to initialize deposit';
        });
      }
    } catch (e) {
      debugPrint('Deposit error: $e');
      if (mounted) {
        setState(() {
          _errorMessage = 'An error occurred. Please try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: AppDimens.horizontalPadding(context),
              vertical: 12,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DepositAmountInput(
                  controller: _amountController,
                  platformFee: _platformFee,
                  currentAmount: _amount,
                  availableBalance: _currentBalance,
                  isLoadingBalance: _isLoadingMeta,
                ),
                const SizedBox(height: 20),
                if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.dangerLight,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.danger.withValues(alpha: 0.35),
                        width: AppDimens.borderWidth,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          FeatherIcons.alertCircle,
                          size: 16,
                          color: AppColors.danger,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.danger,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (_amount > 0) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.border,
                        width: AppDimens.borderWidth,
                      ),
                    ),
                    child: Column(
                      children: [
                        _buildBreakdownRow(
                          'Deposit Amount',
                          _formatCurrency(_amount),
                        ),
                        const SizedBox(height: 12),
                        _buildBreakdownRow(
                          'Platform Fee',
                          '- ${_formatCurrency(_platformFee)}',
                          isNegative: true,
                        ),
                        const Divider(height: 24, color: AppColors.border),
                        _buildBreakdownRow(
                          'Estimated Wallet Credit',
                          _formatCurrency(_netCredit),
                          isTotal: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      FeatherIcons.shield,
                      size: 13,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Secured by Paystack · Funds credit instantly',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: AppDimens.horizontalPadding(context),
            vertical: 14,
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
            child: PrimaryButton(
              text: _amount > 0
                  ? 'Deposit ₦${NumberFormat('#,##0').format(_amount)}'
                  : 'Deposit',
              isLoading: _isLoading,
              onPressed: _canDeposit ? _handleDeposit : null,
            ),
          ),
        ),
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
