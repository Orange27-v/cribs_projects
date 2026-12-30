import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/core/utils/formatters.dart';
import 'package:cribs_agents/services/rate_service.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/currency_input_well.dart';
import 'package:cribs_agents/widgets/shimmer_box.dart';
import 'package:cribs_agents/widgets/state_views.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Allows agents to configure their upfront property inspection fee (`₦0`–`₦10,000`).
class SetRateScreen extends StatefulWidget {
  final RateService? rateService;

  const SetRateScreen({
    super.key,
    this.rateService,
  });

  @override
  State<SetRateScreen> createState() => _SetRateScreenState();
}

class _SetRateScreenState extends State<SetRateScreen> {
  static const double _maxRate = 10000.0;
  static const List<double> _presets = [0, 1000, 2000, 3000, 5000, 10000];

  late final RateService _rateService;
  final TextEditingController _amountController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  double _currentBookingFees = 0.0;
  double? _editedAmount;
  String? _errorMessage;
  String? _statusMessage;
  bool _isStatusError = false;

  @override
  void initState() {
    super.initState();
    _rateService = widget.rateService ?? RateService();
    _amountController.addListener(_onAmountChanged);
    _fetchCurrentBookingFees();
  }

  @override
  void dispose() {
    _amountController.removeListener(_onAmountChanged);
    _amountController.dispose();
    super.dispose();
  }

  void _onAmountChanged() {
    final text = _amountController.text.replaceAll(',', '').trim();
    setState(() {
      _editedAmount = text.isEmpty ? null : double.tryParse(text);
      if (_statusMessage != null) _statusMessage = null;
    });
  }

  String _formatInputValue(double value) {
    final fmt = NumberFormat('#,##0');
    if (value % 1 == 0) return fmt.format(value.toInt());
    final intPart = fmt.format(value.truncate());
    final decPart = value.toStringAsFixed(2).split('.')[1];
    return '$intPart.$decPart';
  }

  bool get _hasInvalidAmount =>
      _amountController.text.trim().isNotEmpty &&
      (_editedAmount == null || _editedAmount! < 0 || _editedAmount! > _maxRate);

  bool get _hasChanged =>
      _editedAmount != null &&
      (_editedAmount! - _currentBookingFees).abs() >= 0.01;

  bool get _canSave =>
      !_isSaving &&
      _editedAmount != null &&
      !_hasInvalidAmount &&
      _hasChanged;

  Future<void> _fetchCurrentBookingFees() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await _rateService.getBookingFees();

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      if (result['success'] == true) {
        _currentBookingFees = (result['booking_fees'] ?? 0.0).toDouble();
        _amountController.text = _formatInputValue(_currentBookingFees);
      } else {
        _errorMessage = result['message']?.toString();
      }
    });
  }

  Future<void> _saveBookingFees() async {
    FocusScope.of(context).unfocus();
    final amount = _editedAmount;

    if (amount == null || amount < 0) {
      setState(() {
        _statusMessage = 'Please enter a valid amount';
        _isStatusError = true;
      });
      return;
    }

    if (amount > _maxRate) {
      setState(() {
        _statusMessage = 'Maximum booking fee is ₦10,000';
        _isStatusError = true;
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _statusMessage = null;
    });

    final result = await _rateService.setBookingFees(amount);

    if (!mounted) return;
    setState(() {
      _isSaving = false;
      if (result['success'] == true) {
        _currentBookingFees = (result['booking_fees'] ?? amount).toDouble();
        _amountController.text = _formatInputValue(_currentBookingFees);
        _editedAmount = _currentBookingFees;
        _statusMessage = 'Inspection rate updated successfully!';
        _isStatusError = false;
      } else {
        _statusMessage =
            result['message']?.toString() ?? 'Failed to update inspection rate';
        _isStatusError = true;
      }
    });
  }

  String _formatCurrency(double amount) {
    return NumberFormat.currency(
      locale: 'en_NG',
      symbol: '₦',
      decimalDigits: 2,
    ).format(amount);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSaving,
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppHeaderBar(
            title: 'Set Rate',
            onBack: () {
              if (!_isSaving) Navigator.of(context).pop();
            },
          ),
          body: _isLoading
              ? _buildLoadingState(context)
              : _errorMessage != null
                  ? _buildErrorState()
                  : Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            padding: EdgeInsets.symmetric(
                              horizontal: AppDimens.horizontalPadding(context),
                              vertical: 16,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildCurrentRateCard(),
                                const SizedBox(height: 14),
                                if (_statusMessage != null) ...[
                                  _buildStatusBanner(),
                                  const SizedBox(height: 14),
                                ],
                                _buildSetRateCard(),
                              ],
                            ),
                          ),
                        ),
                        _buildBottomSaveBar(context),
                      ],
                    ),
        ),
      ),
    );
  }

  Widget _buildLoadingState(BuildContext context) {
    final hPad = AppDimens.horizontalPadding(context);
    return ListView(
      padding: EdgeInsets.all(hPad),
      children: [
        CardContainer(
          padding: const EdgeInsets.all(16),
          borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
          child: const SkeletonListRow(),
        ),
        const SizedBox(height: 14),
        CardContainer(
          padding: const EdgeInsets.all(18),
          borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
          child: Column(
            children: [
              const ShimmerBox(width: 120, height: 14),
              const SizedBox(height: 16),
              const ShimmerBox(width: 150, height: 40),
              const SizedBox(height: 20),
              ShimmerBox(
                height: 84,
                borderRadius: BorderRadius.circular(AppDimens.radius),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState() {
    return CustomRefreshIndicator(
      onRefresh: _fetchCurrentBookingFees,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: ErrorStateView(
              title: 'Could not load rate',
              message: _errorMessage ?? 'Please check your connection.',
              onRetry: _fetchCurrentBookingFees,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBanner() {
    final color = _isStatusError ? AppColors.danger : AppColors.success;
    final bg = _isStatusError ? AppColors.dangerLight : AppColors.successLight;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppDimens.radius),
        border: Border.all(
          color: color.withValues(alpha: 0.35),
          width: AppDimens.borderWidth,
        ),
      ),
      child: Row(
        children: [
          Icon(
            _isStatusError
                ? FeatherIcons.alertCircle
                : FeatherIcons.checkCircle,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _statusMessage!,
              style: AppTextStyles.bodyMedium.copyWith(
                fontSize: 13.5,
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentRateCard() {
    final bool isFree = _currentBookingFees == 0;

    return CardContainer(
      padding: const EdgeInsets.all(16),
      borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: isFree ? AppColors.successLight : AppColors.primaryLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              FeatherIcons.tag,
              size: 18,
              color: isFree ? AppColors.success : AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Current Inspection Rate',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 3),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      _formatCurrency(_currentBookingFees),
                      style: AppTextStyles.h2.copyWith(
                        fontSize: 21,
                        color: AppColors.textPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isFree
                            ? AppColors.successLight
                            : AppColors.primaryLight,
                        borderRadius:
                            BorderRadius.circular(AppDimens.radiusPill),
                      ),
                      child: Text(
                        isFree ? 'Free Mode' : 'Per Visit',
                        style: AppTextStyles.caption.copyWith(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: isFree ? AppColors.success : AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSetRateCard() {
    final fmt = NumberFormat('#,##0');
    final isOverMax = (_editedAmount ?? 0) > _maxRate;
    final double previewAmount =
        (!_hasInvalidAmount && _editedAmount != null)
            ? _editedAmount!
            : _currentBookingFees;

    final helperText = isOverMax
        ? 'Maximum allowed inspection rate is ₦10,000'
        : (_hasInvalidAmount
            ? 'Please enter a valid non-negative amount'
            : '₦0 – ₦10,000 per inspection · Clients pay on booking');

    return CardContainer(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
      borderColor: _hasInvalidAmount
          ? AppColors.danger
          : (_hasChanged ? AppColors.primary : AppColors.border),
      borderWidth: (_hasInvalidAmount || _hasChanged)
          ? 1.2
          : AppDimens.borderWidthMedium,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NeloAmountPanel(
            controller: _amountController,
            label: 'New inspection rate',
            helperText: helperText,
            hasError: _hasInvalidAmount,
          ),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 14),
          Text(
            'QUICK PRESETS',
            style: AppTextStyles.caption.copyWith(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 10),
          NeloPresetGrid(
            options: _presets.map((preset) {
              final label =
                  preset == 0 ? 'Free (₦0)' : '₦${fmt.format(preset)}';
              return NeloPresetOption(
                label: label,
                selected: _editedAmount != null &&
                    (_editedAmount! - preset).abs() < 0.01,
                emphasised: preset == 0,
                onTap: () {
                  final formatted = _formatInputValue(preset);
                  _amountController.text = formatted;
                  _amountController.selection = TextSelection.collapsed(
                    offset: formatted.length,
                  );
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(AppDimens.radius),
              border: Border.all(
                color: AppColors.border,
                width: AppDimens.borderWidth,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  previewAmount == 0
                      ? FeatherIcons.gift
                      : FeatherIcons.checkCircle,
                  size: 15,
                  color: previewAmount == 0
                      ? AppColors.success
                      : AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    previewAmount == 0
                        ? 'Free inspection mode attracts more client requests.'
                        : 'Clients pay ${AppFormatters.formatNaira(previewAmount)} upfront when booking.',
                    style: AppTextStyles.bodySmall.copyWith(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomSaveBar(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppDimens.horizontalPadding(context),
        12,
        AppDimens.horizontalPadding(context),
        14,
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
          text: _editedAmount != null
              ? 'Save Rate · ₦${NumberFormat('#,##0').format(_editedAmount)}'
              : 'Save Rate',
          icon: _canSave ? const Icon(FeatherIcons.check) : null,
          isLoading: _isSaving,
          onPressed: _canSave ? _saveBookingFees : null,
        ),
      ),
    );
  }
}
