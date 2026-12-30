import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/services/wallet_service.dart';
import 'package:cribs_agents/utils/snackbar_helper.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/shimmer_box.dart';
import 'package:cribs_agents/widgets/state_views.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Displays fintech receipt details and balance impact for a wallet transaction.
class TransactionDetailsScreen extends StatefulWidget {
  final int transactionId;
  final String? transactionTitle;
  final WalletService? walletService;

  const TransactionDetailsScreen({
    super.key,
    required this.transactionId,
    this.transactionTitle,
    this.walletService,
  });

  @override
  State<TransactionDetailsScreen> createState() =>
      _TransactionDetailsScreenState();
}

class _TransactionDetailsScreenState extends State<TransactionDetailsScreen> {
  late final WalletService _walletService;

  bool _isLoading = true;
  String? _errorMessage;
  Map<String, dynamic>? _transaction;

  @override
  void initState() {
    super.initState();
    _walletService = widget.walletService ?? WalletService();
    _loadTransactionDetails();
  }

  Future<void> _loadTransactionDetails() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result =
        await _walletService.getTransactionDetails(widget.transactionId);

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      if (result['success'] == true && result['data'] is Map) {
        _transaction = Map<String, dynamic>.from(result['data'] as Map);
      } else {
        _errorMessage =
            result['message']?.toString() ?? 'Failed to load details';
      }
    });
  }

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    SnackbarHelper.showSuccess(context, 'Copied to clipboard');
  }

  double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '0') ?? 0.0;
  }

  String _formatCurrency(double? amount) {
    if (amount == null) return '₦0.00';
    return NumberFormat.currency(
      locale: 'en_NG',
      symbol: '₦',
      decimalDigits: 2,
    ).format(amount);
  }

  String _formatDate(dynamic dateStr) {
    if (dateStr == null) return '-';
    final parsed = DateTime.tryParse(dateStr.toString());
    if (parsed == null) return dateStr.toString();
    return DateFormat('MMM d, yyyy • h:mm a').format(parsed.toLocal());
  }

  String _resolveHeaderTitle() {
    final type = (_transaction?['type'] ?? _transaction?['transaction_type'])
            ?.toString()
            .toLowerCase() ??
        '';
    final rawTitle = (widget.transactionTitle ?? '').toLowerCase();

    if (type == 'withdrawal' || rawTitle.contains('withdrawal')) {
      return 'Withdrawal Details';
    }
    if (type == 'deposit' || rawTitle.contains('deposit')) {
      return 'Deposit Details';
    }
    if (type == 'refund') return 'Refund Details';
    if (type == 'escrow_release' || type == 'escrow_hold') {
      return 'Escrow Details';
    }
    if (type == 'platform_fee') return 'Fee Details';
    if (type == 'subscription') return 'Subscription Details';
    return 'Transaction Details';
  }

  String _getTransactionTypeLabel(String type) {
    switch (type.toLowerCase()) {
      case 'deposit':
        return 'Deposit';
      case 'withdrawal':
        return 'Withdrawal';
      case 'refund':
        return 'Refund';
      case 'escrow_release':
        return 'Escrow Released';
      case 'escrow_hold':
        return 'Escrow Hold';
      case 'platform_fee':
        return 'Platform Fee';
      case 'subscription':
        return 'Subscription';
      default:
        return 'Transaction';
    }
  }

  ({Color fg, Color bg}) _statusColors(String status) {
    switch (status.toLowerCase()) {
      case 'success':
      case 'completed':
        return (fg: AppColors.success, bg: AppColors.successLight);
      case 'pending':
        return (fg: AppColors.warning, bg: AppColors.warningLight);
      case 'processing':
        return (fg: AppColors.info, bg: AppColors.infoLight);
      case 'failed':
      case 'cancelled':
        return (fg: AppColors.danger, bg: AppColors.dangerLight);
      default:
        return (fg: AppColors.textSecondary, bg: AppColors.surfaceSubtle);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppHeaderBar(
        title: _resolveHeaderTitle(),
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    final hPad = AppDimens.horizontalPadding(context);

    if (_isLoading) {
      return ListView(
        padding: EdgeInsets.all(hPad),
        children: [
          CardContainer(
            padding: const EdgeInsets.all(20),
            borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
            child: const SkeletonListRow(),
          ),
          const SizedBox(height: 14),
          CardContainer(
            padding: const EdgeInsets.all(16),
            borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
            child: const SkeletonListRow(),
          ),
        ],
      );
    }

    if (_errorMessage != null) {
      return CustomRefreshIndicator(
        onRefresh: _loadTransactionDetails,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: ErrorStateView(
                title: 'Error Loading Details',
                message: _errorMessage!,
                onRetry: _loadTransactionDetails,
              ),
            ),
          ),
        ),
      );
    }

    if (_transaction == null) {
      return const EmptyStateView(
        icon: FeatherIcons.fileText,
        title: 'Transaction not found',
        subtitle: 'Details for this transaction could not be located.',
      );
    }

    final tx = _transaction!;
    final bool isCredit = tx['is_credit'] == true;
    final String type =
        (tx['type'] ?? tx['transaction_type'])?.toString() ?? '';
    final String status = tx['status']?.toString() ?? '';
    final double amount = _toDouble(tx['amount']);
    final double fee = _toDouble(tx['fee']);
    final double netAmount = _toDouble(tx['net_amount']);
    final double balanceBefore = _toDouble(tx['balance_before']);
    final double balanceAfter = _toDouble(tx['balance_after']);
    final statusPalette = _statusColors(status);
    final String? description = tx['description']?.toString();
    final String? reference = tx['reference']?.toString();

    return CustomRefreshIndicator(
      onRefresh: _loadTransactionDetails,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 24),
        child: Column(
          children: [
            _buildHeroSummaryCard(
              isCredit: isCredit,
              typeLabel: _getTransactionTypeLabel(type),
              status: status,
              statusPalette: statusPalette,
              amount: amount,
              formattedDate: _formatDate(tx['created_at']),
            ),
            const SizedBox(height: 16),
            CardContainer(
              padding: const EdgeInsets.all(16),
              borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Transaction Details',
                    style: AppTextStyles.h3.copyWith(fontSize: 16),
                  ),
                  const SizedBox(height: 10),
                  _buildDetailRow(
                    'Status',
                    status.isEmpty ? 'UNKNOWN' : status.toUpperCase(),
                    valueColor: statusPalette.fg,
                    isBold: true,
                  ),
                  const Divider(height: 1, color: AppColors.border),
                  _buildDetailRow(
                    'Date',
                    _formatDate(tx['created_at']),
                  ),
                  if (reference != null && reference.isNotEmpty) ...[
                    const Divider(height: 1, color: AppColors.border),
                    _buildDetailRow(
                      'Reference',
                      reference,
                      onCopy: () => _copyToClipboard(reference),
                    ),
                  ],
                  if (description != null && description.trim().isNotEmpty) ...[
                    const Divider(height: 1, color: AppColors.border),
                    _buildDetailRow(
                      'Description',
                      description.trim(),
                    ),
                  ],
                  if (fee > 0) ...[
                    const Divider(height: 1, color: AppColors.border),
                    _buildDetailRow(
                      'Fee',
                      _formatCurrency(fee),
                      valueColor: AppColors.danger,
                    ),
                  ],
                  const Divider(height: 1, color: AppColors.border),
                  _buildDetailRow(
                    'Net Amount',
                    _formatCurrency(netAmount),
                    valueColor: isCredit ? AppColors.success : AppColors.danger,
                    isBold: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            CardContainer(
              padding: const EdgeInsets.all(16),
              borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Balance Impact',
                    style: AppTextStyles.h3.copyWith(fontSize: 16),
                  ),
                  const SizedBox(height: 10),
                  _buildDetailRow(
                    'Before',
                    _formatCurrency(balanceBefore),
                  ),
                  const Divider(height: 1, color: AppColors.border),
                  _buildDetailRow(
                    'After',
                    _formatCurrency(balanceAfter),
                    valueColor: AppColors.primary,
                    isBold: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroSummaryCard({
    required bool isCredit,
    required String typeLabel,
    required String status,
    required ({Color fg, Color bg}) statusPalette,
    required double amount,
    required String formattedDate,
  }) {
    final Color iconBg =
        isCredit ? AppColors.successLight : AppColors.dangerLight;
    final Color iconFg = isCredit ? AppColors.success : AppColors.danger;

    return CardContainer(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
      child: Column(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isCredit
                  ? FeatherIcons.arrowDownLeft
                  : FeatherIcons.arrowUpRight,
              color: iconFg,
              size: 22,
            ),
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '${isCredit ? '+' : '-'} ${_formatCurrency(amount)}',
              style: AppTextStyles.displayLarge.copyWith(
                fontSize: 30,
                color: AppColors.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                  border: Border.all(
                    color: AppColors.border,
                    width: AppDimens.borderWidth,
                  ),
                ),
                child: Text(
                  typeLabel,
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (status.isNotEmpty)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusPalette.bg,
                    borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                  ),
                  child: Text(
                    status.toUpperCase(),
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: statusPalette.fg,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            formattedDate,
            style: AppTextStyles.bodySmall.copyWith(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(
    String label,
    String value, {
    Color? valueColor,
    bool isBold = false,
    VoidCallback? onCopy,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyles.bodyMedium,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(
                  child: Text(
                    value,
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
                      color: valueColor ?? AppColors.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    textAlign: TextAlign.right,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 2,
                  ),
                ),
                if (onCopy != null) ...[
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: onCopy,
                    child: const Icon(
                      FeatherIcons.copy,
                      size: 15,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
