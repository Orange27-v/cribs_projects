import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/core/utils/formatters.dart';
import 'package:cribs_arena/models/agent.dart';
import 'package:cribs_arena/provider/user_provider.dart';
import 'package:cribs_arena/screens/booking/booking_confirmation_screen.dart';
import 'package:cribs_arena/screens/booking/calendar.dart';
import 'package:cribs_arena/screens/booking/payment.dart';
import 'package:cribs_arena/screens/booking/payment_webview_screen.dart';
import 'package:cribs_arena/screens/booking/timepicker.dart';
import 'package:cribs_arena/services/booking_service.dart';
import 'package:cribs_arena/services/property_service.dart';
import 'package:cribs_arena/services/property_tracking_service.dart';
import 'package:cribs_arena/utils/snackbar_helper.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/app_network_image.dart';
import 'package:cribs_arena/widgets/content_card.dart';
import 'package:cribs_arena/widgets/status_badge.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flash/flash.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class BookingScreen extends StatefulWidget {
  final Agent agent;
  final int? propertyDbId;
  final BookingService? bookingService;
  final PropertyService? propertyService;
  final PropertyTrackingService? trackingService;

  const BookingScreen({
    super.key,
    required this.agent,
    this.propertyDbId,
    this.bookingService,
    this.propertyService,
    this.trackingService,
  });

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final PageController _pageController = PageController();
  late final BookingService _bookingService;
  late final PropertyService _propertyService;
  late final PropertyTrackingService _trackingService;
  late final bool _ownsServices;

  int _currentStep = 0;
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  String? _propertyImageUrl;
  bool _isProcessingPayment = false;

  double _platformFee = 700.0;
  bool _isVerifyingInBackground = false;

  @override
  void initState() {
    super.initState();
    _ownsServices = widget.bookingService == null;
    _bookingService = widget.bookingService ?? BookingService();
    _propertyService = widget.propertyService ?? PropertyService();
    _trackingService = widget.trackingService ?? PropertyTrackingService();
    _fetchPropertyDetails();
    _fetchPlatformFee();
  }

  @override
  void dispose() {
    _pageController.dispose();
    if (_ownsServices) {
      _bookingService.dispose();
    }
    if (widget.propertyService == null) {
      _propertyService.dispose();
    }
    super.dispose();
  }

  Future<void> _fetchPlatformFee() async {
    try {
      final fee = await _bookingService.getPlatformFee();
      if (!mounted) return;
      setState(() => _platformFee = fee);
    } catch (e) {
      debugPrint('Platform fee fetch error: $e');
    }
  }

  Future<void> _fetchPropertyDetails() async {
    if (widget.propertyDbId == null) return;
    try {
      final property = await _propertyService
          .getPropertyDetails(widget.propertyDbId!.toString());
      if (!mounted) return;
      if (property.images.isNotEmpty) {
        setState(() => _propertyImageUrl = property.images.first);
      }
    } catch (e) {
      debugPrint('Property fetch error: $e');
    }
  }

  double _bookingFee() {
    final fees = widget.agent.bookingFees;
    return (fees != null && fees > 0) ? fees : 1000.0;
  }

  String _formattedTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  void _goToStep(int step) {
    if (step == _currentStep || step < 0 || step > 2) return;
    if (step > 0 && _selectedDate == null) {
      SnackbarHelper.showInfo(
        context,
        'Select an inspection date first',
        position: FlashPosition.bottom,
      );
      return;
    }
    if (step > 1 && _selectedTime == null) {
      SnackbarHelper.showInfo(
        context,
        'Select an inspection time slot',
        position: FlashPosition.bottom,
      );
      return;
    }
    setState(() => _currentStep = step);
    _pageController.animateToPage(
      step,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  void _onNextStep() {
    if (_currentStep == 0) {
      if (_selectedDate == null) {
        SnackbarHelper.showInfo(
          context,
          'Please select an inspection date to continue',
          position: FlashPosition.bottom,
        );
        return;
      }
      _goToStep(1);
    } else if (_currentStep == 1) {
      if (_selectedTime == null) {
        SnackbarHelper.showInfo(
          context,
          'Please select a preferred time slot',
          position: FlashPosition.bottom,
        );
        return;
      }
      _goToStep(2);
    } else {
      _startPayment();
    }
  }

  Future<void> _verifyAndFinalizeBooking({
    required int agentId,
    required String reference,
    required DateTime date,
    required String formattedTime,
    required double amount,
  }) async {
    if (_isVerifyingInBackground) return;
    _isVerifyingInBackground = true;
    if (mounted) setState(() => _isProcessingPayment = true);

    const int maxRetries = 3;
    int retryCount = 0;

    while (retryCount < maxRetries) {
      try {
        if (retryCount > 0) {
          await Future.delayed(Duration(seconds: retryCount * 2));
        }

        final finalizeResponse = await _bookingService.finalizeBooking(
          agentId: agentId,
          propertyDbId: widget.propertyDbId,
          paystackReference: reference,
          inspectionDate: date.toIso8601String().split('T')[0],
          inspectionTime: formattedTime,
          amount: amount,
          paymentMethod: 'Paystack',
        );

        if (!mounted) return;

        if (finalizeResponse['message'] == 'Booking finalized successfully.') {
          _isVerifyingInBackground = false;
          if (widget.propertyDbId != null) {
            _trackingService
                .incrementInspectionBookingCount(
                  widget.propertyDbId.toString(),
                )
                .catchError((_) => <String, dynamic>{});
          }

          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
              builder: (_) => BookingConfirmationScreen(
                agentName: widget.agent.fullName,
                agentImageUrl: widget.agent.profileImage,
                propertyImageUrl: _propertyImageUrl ?? '',
                selectedDate: date,
                formattedTime: formattedTime,
              ),
            ),
            (route) => false,
          );
          return;
        } else {
          final msg = finalizeResponse['message']?.toString() ??
              'Booking finalization failed.';
          if (msg.toLowerCase().contains('not found') &&
              retryCount < maxRetries - 1) {
            retryCount++;
            continue;
          }
          throw Exception(msg);
        }
      } catch (e) {
        if (e.toString().toLowerCase().contains('not found') &&
            retryCount < maxRetries - 1) {
          retryCount++;
          continue;
        }

        if (mounted) {
          setState(() => _isProcessingPayment = false);
          _isVerifyingInBackground = false;
          final errorMessage =
              e.toString().replaceAll('Exception:', '').trim();
          SnackbarHelper.showError(
            context,
            'Failed: $errorMessage',
            position: FlashPosition.bottom,
          );
        } else {
          _isVerifyingInBackground = false;
        }
        return;
      }
    }

    _isVerifyingInBackground = false;
    if (mounted && _isProcessingPayment) {
      setState(() => _isProcessingPayment = false);
    }
  }

  Future<void> _startPayment() async {
    if (_isProcessingPayment) return;
    setState(() => _isProcessingPayment = true);

    try {
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      if (userProvider.user?['id'] == null) {
        throw Exception('Please sign in to continue with booking');
      }
      final email = userProvider.email.trim();
      if (email.isEmpty) {
        throw Exception('Account email is required for payment');
      }

      final date = _selectedDate;
      final time = _selectedTime;
      if (date == null || time == null) {
        setState(() => _isProcessingPayment = false);
        SnackbarHelper.showError(
          context,
          'Select inspection date and time first',
          position: FlashPosition.bottom,
        );
        return;
      }

      final agentId = int.tryParse(widget.agent.agentId.toString());
      if (agentId == null) {
        throw Exception('Invalid agent identifier');
      }

      final bookingFee = _bookingFee();
      final totalAmount = bookingFee + _platformFee;
      final formattedTimeStr = _formattedTime(time);

      final initResponse = await _bookingService.initializePaystackTransaction(
        totalAmount,
        email,
        {
          'user_id': userProvider.user!['user_id'],
          'agent_id': agentId,
          'property_id': widget.propertyDbId,
          'platform_fee': _platformFee,
        },
      );

      final authorizationUrl =
          initResponse['data']?['authorization_url']?.toString();
      final reference = initResponse['data']?['reference']?.toString();

      if (authorizationUrl == null ||
          authorizationUrl.isEmpty ||
          reference == null ||
          reference.isEmpty) {
        throw Exception('Payment initialization failed');
      }

      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PaymentWebViewScreen(
            authorizationUrl: authorizationUrl,
            reference: reference,
            onPaymentDetected: () {
              _verifyAndFinalizeBooking(
                agentId: agentId,
                reference: reference,
                date: date,
                formattedTime: formattedTimeStr,
                amount: bookingFee,
              );
            },
            onCancel: () {
              if (mounted) {
                setState(() => _isProcessingPayment = false);
                _isVerifyingInBackground = false;
              }
            },
          ),
        ),
      );

      // Safety reset if WebView popped without starting verification or calling onCancel.
      if (mounted && !_isVerifyingInBackground && _isProcessingPayment) {
        setState(() => _isProcessingPayment = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isProcessingPayment = false);
        _isVerifyingInBackground = false;
        SnackbarHelper.showError(
          context,
          'Error: $e',
          position: FlashPosition.bottom,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Column(
            children: [
              AppHeaderBar(
                title: 'Book Inspection',
                subtitle: 'Step ${_currentStep + 1} of 3',
                bottom: _BookingStepProgress(
                  currentStep: _currentStep,
                  hasDate: _selectedDate != null,
                  hasTime: _selectedTime != null,
                  onStepTap: _goToStep,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimens.screenPaddingH,
                  12,
                  AppDimens.screenPaddingH,
                  8,
                ),
                child: _buildAgentHeaderCard(),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimens.screenPaddingH,
                  ),
                  child: PageView(
                    controller: _pageController,
                    physics: const NeverScrollableScrollPhysics(),
                    onPageChanged: (page) =>
                        setState(() => _currentStep = page),
                    children: [
                      SingleChildScrollView(
                        padding: const EdgeInsets.only(top: 4, bottom: 16),
                        child: CalendarWidget(
                          initialDate: _selectedDate,
                          onDateSelected: (d) {
                            setState(() {
                              _selectedDate = d;
                              final now = DateTime.now();
                              final isToday = d.year == now.year &&
                                  d.month == now.month &&
                                  d.day == now.day;
                              if (isToday &&
                                  _selectedTime != null &&
                                  (_selectedTime!.hour < now.hour ||
                                      (_selectedTime!.hour == now.hour &&
                                          _selectedTime!.minute <=
                                              now.minute))) {
                                _selectedTime = null;
                              }
                            });
                          },
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 4, bottom: 16),
                        child: TimePickerWidget(
                          selectedDate: _selectedDate,
                          initialTime: _selectedTime,
                          onChangeDate: () => _goToStep(0),
                          onTimeSelected: (t) =>
                              setState(() => _selectedTime = t),
                        ),
                      ),
                      SingleChildScrollView(
                        padding: const EdgeInsets.only(top: 4, bottom: 16),
                        child: PaymentWidget(
                          payeeId: widget.agent.id,
                          agentName: widget.agent.fullName,
                          agentImageUrl: widget.agent.profileImage,
                          bookingFee: _bookingFee(),
                          platformFee: _platformFee,
                          selectedDate: _selectedDate,
                          selectedTime: _selectedTime,
                          onPay: _startPayment,
                          isProcessing: _isProcessingPayment,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _buildBottomBar(),
            ],
          ),
          if (_isProcessingPayment)
            Container(
              color: Colors.black.withValues(alpha: 0.48),
              child: Center(
                child: ContentCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 22,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Finalizing Booking...',
                        style: AppTextStyles.h3.copyWith(fontSize: 15),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAgentHeaderCard() {
    final name = widget.agent.fullName.isNotEmpty
        ? widget.agent.fullName
        : 'Verified Agent';
    final dateText = _selectedDate != null
        ? DateFormat('EEE, MMM d').format(_selectedDate!)
        : null;
    final timeText = _selectedTime?.format(context);

    return ContentCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surfaceSubtle,
              border: Border.all(
                color: AppColors.border,
                width: AppDimens.borderWidth,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: AppNetworkImage.avatar(imagePath: widget.agent.profileImage),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  name,
                  style: AppTextStyles.h3.copyWith(fontSize: 14.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  dateText != null && timeText != null
                      ? '$dateText • $timeText'
                      : (dateText ?? (widget.agent.area ?? 'Property Inspection')),
                  style: AppTextStyles.bodySmall.copyWith(
                    color: dateText != null
                        ? AppColors.primary
                        : AppColors.textSecondary,
                    fontWeight:
                        dateText != null ? FontWeight.w600 : FontWeight.w400,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          StatusBadge(
            text: AppFormatters.formatCompactNaira(_bookingFee()),
            color: AppColors.primary,
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    if (_currentStep == 2) {
      return Container(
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
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimens.screenPaddingH,
              10,
              AppDimens.screenPaddingH,
              10,
            ),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _isProcessingPayment ? null : () => _goToStep(1),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 46),
                  side: const BorderSide(
                    color: AppColors.border,
                    width: AppDimens.borderWidth,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                  ),
                ),
                icon: const Icon(FeatherIcons.chevronLeft, size: 17),
                label: const Text('Back to Time Slot'),
              ),
            ),
          ),
        ),
      );
    }

    final bool canProceed =
        _currentStep == 0 ? _selectedDate != null : _selectedTime != null;
    final String ctaLabel =
        _currentStep == 0 ? 'Continue to Time' : 'Review Checkout';

    return Container(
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
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimens.screenPaddingH,
            10,
            AppDimens.screenPaddingH,
            10,
          ),
          child: Row(
            children: [
              if (_currentStep > 0) ...[
                OutlinedButton(
                  onPressed: _isProcessingPayment
                      ? null
                      : () => _goToStep(_currentStep - 1),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    side: const BorderSide(
                      color: AppColors.border,
                      width: AppDimens.borderWidth,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                    ),
                  ),
                  child: const Text('Back'),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: canProceed ? _onNextStep : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.textInverse,
                    disabledBackgroundColor:
                        AppColors.primary.withValues(alpha: 0.35),
                    disabledForegroundColor:
                        AppColors.textInverse.withValues(alpha: 0.85),
                    minimumSize: const Size(0, 48),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                    ),
                  ),
                  icon: const Icon(
                    FeatherIcons.arrowRight,
                    size: 16,
                    color: AppColors.textInverse,
                  ),
                  label: Text(
                    ctaLabel,
                    style: AppTextStyles.button.copyWith(
                      color: AppColors.textInverse,
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BookingStepProgress extends StatelessWidget {
  final int currentStep;
  final bool hasDate;
  final bool hasTime;
  final ValueChanged<int> onStepTap;

  const _BookingStepProgress({
    required this.currentStep,
    required this.hasDate,
    required this.hasTime,
    required this.onStepTap,
  });

  @override
  Widget build(BuildContext context) {
    final steps = [
      ('Date', hasDate),
      ('Time', hasTime),
      ('Checkout', false),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimens.screenPaddingH,
        0,
        AppDimens.screenPaddingH,
        10,
      ),
      child: Row(
        children: List.generate(steps.length, (i) {
          final active = i == currentStep;
          final completed = steps[i].$2 && i < currentStep;
          return Expanded(
            child: InkWell(
              onTap: () => onStepTap(i),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: EdgeInsets.only(right: i < 2 ? 6 : 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          completed
                              ? FeatherIcons.checkCircle
                              : (active
                                  ? FeatherIcons.disc
                                  : FeatherIcons.circle),
                          size: 12,
                          color: (active || completed)
                              ? AppColors.primary
                              : AppColors.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            steps[i].$1,
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 11.5,
                              fontWeight:
                                  active ? FontWeight.w700 : FontWeight.w600,
                              color: (active || completed)
                                  ? AppColors.primary
                                  : AppColors.textMuted,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Container(
                      height: 3,
                      decoration: BoxDecoration(
                        color: (active || completed)
                            ? AppColors.primary
                            : AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
