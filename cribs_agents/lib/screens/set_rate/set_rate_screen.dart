import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/services/rate_service.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/currency_input_well.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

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
      _editedAmount != null && (_editedAmount! - _currentBookingFees).abs() >= 0.01;

  bool get _canSave =>
      !_isSaving &&
      _editedAmount != null &&
      !_hasInvalidAmount &&
      _hasChanged;

  /// Fetch the current booking fees from the server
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

  /// Save the booking fees to the server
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

  /// Format currency for display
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
              ? const Center(child: CustomLoadingIndicator())
              : _errorMessage != null
                  ? _buildErrorState()
                  : Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            padding: EdgeInsets.symmetric(
                              horizontal: AppDimens.horizontalPadding(context),
                              vertical: 20,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildCurrentRateCard(),
                                const SizedBox(height: 16),
                                if (_statusMessage != null) ...[
                                  _buildStatusBanner(),
                                  const SizedBox(height: 16),
                                ],
                                _buildSetRateCard(),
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
                            child: PrimaryButton(
                              text: _editedAmount != null
                                  ? 'Save Rate · ₦${NumberFormat('#,##0').format(_editedAmount)}'
                                  : 'Save Rate',
                              isLoading: _isSaving,
                              onPressed: _canSave ? _saveBookingFees : null,
                            ),
                          ),
                        ),
                      ],
                    ),
        ),
      ),
    );
  }

  Widget _buildStatusBanner() {
    final color = _isStatusError ? AppColors.danger : AppColors.success;
    final bg =
        _isStatusError ? AppColors.dangerLight : AppColors.successLight;
    return Container(
      padding: const EdgeInsets.all(12),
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
            _isStatusError ? FeatherIcons.alertCircle : FeatherIcons.checkCircle,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _statusMessage!,
              style: AppTextStyles.bodyMedium.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: NetworkErrorWidget(
          errorMessage: _errorMessage,
          onRefresh: _fetchCurrentBookingFees,
          title: 'Error Loading Rate',
        ),
      ),
    );
  }

  Widget _buildCurrentRateCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.textInverse.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(AppDimens.radius),
                ),
                child: const Icon(
                  FeatherIcons.tag,
                  color: AppColors.textInverse,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Current Inspection Rate',
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textInverse.withValues(alpha: 0.9),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            _formatCurrency(_currentBookingFees),
            style: AppTextStyles.h1.copyWith(
              fontSize: 30,
              color: AppColors.textInverse,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _currentBookingFees == 0
                ? 'Free property inspections enabled'
                : 'per property inspection',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textInverse.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSetRateCard() {
    final fmt = NumberFormat('#,##0');
    final isOverMax = (_editedAmount ?? 0) > _maxRate;

    final helperText = isOverMax
        ? 'Maximum allowed inspection rate is ₦10,000'
        : (_hasInvalidAmount
            ? 'Please enter a valid non-negative amount'
            : '₦0 – ₦10,000 per inspection · Clients pay on booking');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NeloAmountPanel(
          controller: _amountController,
          label: 'New inspection rate',
          subtitle: 'Current rate : ${_formatCurrency(_currentBookingFees)}',
          helperText: helperText,
          hasError: _hasInvalidAmount,
        ),
        const SizedBox(height: 14),
        NeloPresetGrid(
          options: _presets.map((preset) {
            final label = preset == 0 ? 'Free (₦0)' : '₦${fmt.format(preset)}';
            return NeloPresetOption(
              label: label,
              selected: _editedAmount != null && (_editedAmount! - preset).abs() < 0.01,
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
      ],
    );
  }
}
