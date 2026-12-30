import 'dart:async';
import 'dart:io';

import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/models/agent_plan.dart';
import 'package:cribs_agents/screens/plans/billing_status_screen.dart';
import 'package:cribs_agents/screens/plans/payment_result_screens.dart';
import 'package:cribs_agents/screens/plans/payment_webview_screen.dart';
import 'package:cribs_agents/screens/plans/subscription_history_screen.dart';
import 'package:cribs_agents/screens/plans/widget/active_subscription_banner.dart';
import 'package:cribs_agents/screens/plans/widget/checkout_sheet.dart';
import 'package:cribs_agents/screens/plans/widget/plan_card.dart';
import 'package:cribs_agents/screens/plans/widget/subscription_info_modal.dart';
import 'package:cribs_agents/services/plan_service.dart';
import 'package:cribs_agents/utils/snackbar_helper.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/segmented_pill_bar.dart';
import 'package:cribs_agents/widgets/state_views.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:intl/intl.dart';

class PlansScreen extends StatefulWidget {
  final PlanService? planService;

  const PlansScreen({super.key, this.planService});

  @override
  State<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends State<PlansScreen> {
  late final PlanService _planService;
  late Future<List<AgentPlan>> _plansFuture;
  Map<String, dynamic>? _currentSubscription;
  bool _isLoadingSubscription = true;
  bool _isStatusScreenOpen = false;
  bool _isIapBusy = false;
  double _platformFee = 300.0;

  PageController? _pageController;
  double _lastViewportFraction = 0.86;
  int _currentPageIndex = 0;
  bool _hasPositionedInitialPage = false;

  StreamSubscription<Map<String, dynamic>?>? _streamSubscription;
  StreamSubscription<PurchaseResult>? _purchaseResultSubscription;

  @override
  void initState() {
    super.initState();
    _planService = widget.planService ?? PlanService();
    _loadData();
  }

  @override
  void dispose() {
    _streamSubscription?.cancel();
    _purchaseResultSubscription?.cancel();
    _pageController?.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _plansFuture = _planService.fetchPlans();
      _isLoadingSubscription = true;
    });

    _streamSubscription?.cancel();
    _streamSubscription = PlanService.subscriptionStream.listen((subscription) {
      if (mounted) {
        setState(() {
          _currentSubscription = subscription;
          _isLoadingSubscription = false;
        });
      }
    });

    _purchaseResultSubscription?.cancel();
    _purchaseResultSubscription =
        PlanService.purchaseResultStream.listen((result) {
      if (mounted &&
          result.status != PurchaseStatus.canceled &&
          !_isStatusScreenOpen) {
        _isStatusScreenOpen = true;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => BillingStatusScreen(result: result),
          ),
        ).then((_) {
          _isStatusScreenOpen = false;
          if (mounted) {
            _loadData();
          }
        });
      }
    });

    try {
      final subscription = await _planService.getCurrentSubscription();
      if (mounted) {
        setState(() {
          _currentSubscription ??= subscription;
          _isLoadingSubscription = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching current subscription: $e');
      if (mounted) {
        setState(() => _isLoadingSubscription = false);
      }
    }

    try {
      final fee = await _planService.fetchPlatformFee();
      if (mounted) {
        setState(() => _platformFee = fee);
      }
    } catch (e) {
      debugPrint('Error fetching platform fee: $e');
    }

    if (!kIsWeb && Platform.isAndroid) {
      try {
        await _planService.initializeInAppPurchase();
        if (mounted) {
          setState(() {});
        }
      } catch (e) {
        debugPrint('Error initializing IAP: $e');
      }
    }
  }

  bool get hasActiveSubscription {
    if (_currentSubscription == null) return false;
    final status = _currentSubscription!['status'];
    if (status == null || status.toString().toLowerCase() != 'active') {
      return false;
    }

    final endDateStr = _currentSubscription!['end_date'];
    if (endDateStr != null) {
      try {
        final endDate = DateTime.parse(endDateStr.toString());
        if (endDate.isBefore(DateTime.now())) return false;
      } catch (e) {
        debugPrint('Error parsing end_date: $e');
      }
    }
    return true;
  }

  int? get currentPlanId {
    final planId = _currentSubscription?['plan_id'];
    if (planId == null) return null;
    if (planId is int) return planId;
    return int.tryParse(planId.toString());
  }

  String? get subscribedPlanName => _currentSubscription?['plan_name']?.toString();
  String? get subscriptionStartDate =>
      _currentSubscription?['start_date']?.toString();
  String? get subscriptionEndDate =>
      _currentSubscription?['end_date']?.toString();

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      return DateFormat('MMM dd, yyyy').format(date);
    } catch (_) {
      return dateString;
    }
  }

  PageController _ensurePageController(
    List<AgentPlan> plans,
    double availableWidth,
  ) {
    final double targetFraction =
        availableWidth >= 640 ? 0.56 : (availableWidth < 360 ? 0.90 : 0.86);

    if (!_hasPositionedInitialPage && plans.isNotEmpty) {
      _hasPositionedInitialPage = true;
      final activeIndex = currentPlanId != null
          ? plans.indexWhere((plan) => plan.id == currentPlanId)
          : -1;
      _currentPageIndex = activeIndex >= 0 ? activeIndex : 0;
    }

    final int safeIndex = plans.isEmpty
        ? 0
        : _currentPageIndex.clamp(0, plans.length - 1);

    if (_pageController == null ||
        (_lastViewportFraction - targetFraction).abs() > 0.01) {
      _pageController?.dispose();
      _lastViewportFraction = targetFraction;
      _currentPageIndex = safeIndex;
      _pageController = PageController(
        initialPage: safeIndex,
        viewportFraction: targetFraction,
      );
    }

    return _pageController!;
  }

  void _animateToPlan(int index, int planCount) {
    final controller = _pageController;
    if (controller == null || index < 0 || index >= planCount) return;
    setState(() => _currentPageIndex = index);
    controller.animateToPage(
      index,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  Color _accentForPlan(AgentPlan plan) {
    final normalized = plan.name.toLowerCase();
    if (normalized.contains('premium') || normalized.contains('pro')) {
      return AppColors.primaryDark;
    }
    if (normalized.contains('standard')) {
      return AppColors.primary;
    }
    return AppColors.primaryAccent;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppHeaderBar(
        title: 'Subscription Plans',
        actions: [
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const SubscriptionHistoryScreen(),
                ),
              );
            },
            icon: const Icon(FeatherIcons.clock, size: 19),
            tooltip: 'Subscription History',
          ),
          if (_isLoadingSubscription || _isIapBusy)
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: CustomLoadingIndicator(size: 18, strokeWidth: 2),
            ),
        ],
      ),
      body: FutureBuilder<List<AgentPlan>>(
        future: _plansFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CustomLoadingIndicator(size: 42));
          } else if (snapshot.hasError) {
            return _buildErrorState(snapshot.error);
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return _buildEmptyState();
          }

          return _buildPlansContent(snapshot.data!);
        },
      ),
    );
  }

  Widget _buildErrorState(Object? error) {
    return CustomRefreshIndicator(
      onRefresh: _loadData,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: ErrorStateView(
              title: 'Could not load plans',
              message: error.toString().replaceFirst('Exception: ', ''),
              onRetry: _loadData,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return CustomRefreshIndicator(
      onRefresh: _loadData,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: const EmptyStateView(
              icon: FeatherIcons.layers,
              title: 'No plans available',
              subtitle: 'Subscription plans will appear here once configured.',
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlansContent(List<AgentPlan> plans) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double hPad = AppDimens.horizontalPadding(context);
        final PageController controller = _ensurePageController(
          plans,
          constraints.maxWidth,
        );
        final int activeIndex = _currentPageIndex.clamp(0, plans.length - 1);
        final bool compactHeight = constraints.maxHeight < 600;

        if (compactHeight) {
          final double compactCarouselHeight =
              (constraints.maxHeight * 0.72).clamp(340.0, 440.0);
          return Column(
            children: [
              Expanded(
                child: CustomRefreshIndicator(
                  onRefresh: _loadData,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildTopSection(plans, activeIndex, hPad),
                        SizedBox(
                          height: compactCarouselHeight,
                          child: _buildHorizontalCarousel(
                            plans: plans,
                            controller: controller,
                            activeIndex: activeIndex,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _buildDotIndicators(plans, activeIndex),
                        const SizedBox(height: 16),
                        _buildRestoreFooter(context, hPad),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildTopSection(plans, activeIndex, hPad),
            Expanded(
              child: CustomRefreshIndicator(
                onRefresh: _loadData,
                child: _buildHorizontalCarousel(
                  plans: plans,
                  controller: controller,
                  activeIndex: activeIndex,
                ),
              ),
            ),
            const SizedBox(height: 6),
            _buildDotIndicators(plans, activeIndex),
            const SizedBox(height: 10),
            _buildRestoreFooter(context, hPad),
          ],
        );
      },
    );
  }

  Widget _buildTopSection(
    List<AgentPlan> plans,
    int activeIndex,
    double hPad,
  ) {
    return Padding(
      padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasActiveSubscription)
            ActiveSubscriptionBanner(
              planName: subscribedPlanName,
              expiryDate: subscriptionEndDate != null
                  ? _formatDate(subscriptionEndDate!)
                  : null,
            ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Choose Your Plan',
                      style: AppTextStyles.h3.copyWith(fontSize: 17),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Slide right to left to compare agent tiers',
                      style: AppTextStyles.bodySmall.copyWith(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (plans.length > 1) ...[
                _CarouselArrowButton(
                  icon: FeatherIcons.chevronLeft,
                  enabled: activeIndex > 0,
                  tooltip: 'Previous plan',
                  onTap: () => _animateToPlan(activeIndex - 1, plans.length),
                ),
                const SizedBox(width: 6),
                _CarouselArrowButton(
                  icon: FeatherIcons.chevronRight,
                  enabled: activeIndex < plans.length - 1,
                  tooltip: 'Next plan',
                  onTap: () => _animateToPlan(activeIndex + 1, plans.length),
                ),
              ],
            ],
          ),
          if (plans.length > 1) ...[
            const SizedBox(height: 12),
            if (plans.length <= 4)
              SegmentedPillBar(
                items: plans
                    .map((plan) => SegmentTabItem(label: plan.name))
                    .toList(),
                selectedIndex: activeIndex,
                onChanged: (index) => _animateToPlan(index, plans.length),
              )
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: List.generate(plans.length, (index) {
                    final selected = index == activeIndex;
                    return Padding(
                      padding: EdgeInsets.only(right: index == plans.length - 1 ? 0 : 8),
                      child: ChoiceChip(
                        label: Text(plans[index].name),
                        selected: selected,
                        onSelected: (_) => _animateToPlan(index, plans.length),
                        selectedColor: AppColors.primaryLight,
                        backgroundColor: AppColors.surface,
                        labelStyle: AppTextStyles.caption.copyWith(
                          color: selected
                              ? AppColors.primary
                              : AppColors.textSecondary,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w600,
                        ),
                      ),
                    );
                  }),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildHorizontalCarousel({
    required List<AgentPlan> plans,
    required PageController controller,
    required int activeIndex,
  }) {
    return PageView.builder(
      controller: controller,
      scrollDirection: Axis.horizontal,
      physics: const PageScrollPhysics(),
      itemCount: plans.length,
      onPageChanged: (index) {
        if (mounted && _currentPageIndex != index) {
          setState(() => _currentPageIndex = index);
        }
      },
      itemBuilder: (context, index) {
        final plan = plans[index];
        return AnimatedBuilder(
          animation: controller,
          builder: (context, child) {
            final double pageOffset =
                controller.hasClients && controller.position.haveDimensions
                    ? (controller.page ?? activeIndex.toDouble())
                    : activeIndex.toDouble();
            final double delta = (pageOffset - index).abs().clamp(0.0, 1.0);
            final double scale = 1.0 - (delta * 0.055);
            final double opacity = 1.0 - (delta * 0.18);

            return Transform.scale(
              scale: scale,
              alignment: Alignment.topCenter,
              child: Opacity(
                opacity: opacity,
                child: child,
              ),
            );
          },
          child: Align(
            alignment: Alignment.topCenter,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: PlanCard(
                plan: plan,
                isPopular: plan.name.toLowerCase() == 'standard',
                color: _accentForPlan(plan),
                isCurrentPlan: currentPlanId == plan.id,
                hasActiveSubscription: hasActiveSubscription,
                subscriptionEndDate: subscriptionEndDate,
                onSubscribe: () => _showCheckout(plan),
                onViewSubscription: _showSubscriptionInfo,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDotIndicators(List<AgentPlan> plans, int activeIndex) {
    if (plans.length <= 1) return const SizedBox.shrink();
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(plans.length, (index) {
        final bool isActive = index == activeIndex;
        return GestureDetector(
          onTap: () => _animateToPlan(index, plans.length),
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              width: isActive ? 22 : 7,
              height: 7,
              decoration: BoxDecoration(
                color: isActive ? AppColors.primary : AppColors.borderMedium,
                borderRadius: BorderRadius.circular(AppDimens.radiusPill),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildRestoreFooter(BuildContext context, double hPad) {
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
          padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(AppDimens.radius),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.18),
                    width: AppDimens.borderWidth,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 1),
                      child: Icon(
                        FeatherIcons.info,
                        size: 15,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Note: Changed device? Restore your past subscription. Ensure you sign in with the same Google account.',
                        style: AppTextStyles.bodySmall.copyWith(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: _isIapBusy ? null : _restorePurchases,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    backgroundColor:
                        AppColors.primaryLight.withValues(alpha: 0.35),
                    side: const BorderSide(
                      color: AppColors.primary,
                      width: AppDimens.borderWidthMedium,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppDimens.radiusPill),
                    ),
                    minimumSize: const Size(double.infinity, 46),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_isIapBusy)
                        const CustomLoadingIndicator(
                          size: 16,
                          strokeWidth: 2,
                          color: AppColors.primary,
                          backgroundColor: Colors.transparent,
                        )
                      else
                        const Icon(FeatherIcons.rotateCcw, size: 16),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          _isIapBusy
                              ? 'Restoring Subscription...'
                              : 'Restore Past Subscription',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.button.copyWith(
                            fontSize: 14,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSubscriptionInfo() {
    showSubscriptionInfoModal(
      context: context,
      planName: subscribedPlanName,
      startDate: subscriptionStartDate,
      endDate: subscriptionEndDate,
    );
  }

  void _showCheckout(AgentPlan plan) {
    showCheckoutSheet(
      context: context,
      plan: plan,
      platformFee: _platformFee,
      onPayWithGoogle: (!kIsWeb && Platform.isAndroid)
          ? () => _subscribeWithGoogle(plan)
          : null,
      onPayWithPaystack: () => _subscribeWithPaystack(plan),
      onPayWithWallet: () => _subscribeWithWallet(plan),
    );
  }

  Future<void> _subscribeWithPaystack(AgentPlan plan) async {
    if (_isIapBusy) return;
    setState(() => _isIapBusy = true);
    try {
      final session =
          await _planService.initializePaystackSubscription(plan.id);
      if (!mounted) return;
      final authUrl = session['authorization_url'] ?? '';
      final reference = session['reference'] ?? '';
      if (authUrl.isEmpty || reference.isEmpty) {
        throw Exception('Invalid Paystack checkout URL received.');
      }
      await Navigator.push<void>(
        context,
        MaterialPageRoute<void>(
          builder: (_) => PaymentWebViewScreen(
            authorizationUrl: authUrl,
            reference: reference,
          ),
        ),
      );
      if (mounted) {
        _loadData();
      }
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(
          context,
          e.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _isIapBusy = false);
    }
  }

  Future<void> _subscribeWithWallet(AgentPlan plan) async {
    if (_isIapBusy) return;
    setState(() => _isIapBusy = true);
    try {
      await _planService.subscribeWithWallet(plan.id);
      if (!mounted) return;
      await Navigator.push<void>(
        context,
        MaterialPageRoute<void>(
          builder: (_) => const PaymentSuccessScreen(),
        ),
      );
      if (mounted) {
        _loadData();
      }
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(
          context,
          e.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _isIapBusy = false);
    }
  }

  Future<void> _restorePurchases() async {
    if (_isIapBusy) return;

    setState(() => _isIapBusy = true);
    try {
      SnackbarHelper.showInfo(
        context,
        'Checking Google Play for past purchases...',
      );
      await _planService.restorePurchases();
      if (!mounted) return;
      final refreshed = await _planService.getCurrentSubscription();
      if (!mounted) return;
      if (refreshed != null) {
        setState(() => _currentSubscription = refreshed);
      }
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(
          context,
          e.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isIapBusy = false);
      }
    }
  }

  Future<void> _subscribeWithGoogle(AgentPlan plan) async {
    if (_isIapBusy) return;

    setState(() => _isIapBusy = true);
    try {
      await _planService.buySubscription(plan);
    } catch (e) {
      if (mounted) {
        final message = e.toString().replaceFirst('Exception: ', '');
        SnackbarHelper.showError(context, message);
      }
    } finally {
      if (mounted) {
        setState(() => _isIapBusy = false);
      }
    }
  }
}

class _CarouselArrowButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final String tooltip;
  final VoidCallback onTap;

  const _CarouselArrowButton({
    required this.icon,
    required this.enabled,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: enabled ? AppColors.surface : AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(AppDimens.radiusPill),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(AppDimens.radiusPill),
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: enabled ? AppColors.borderMedium : AppColors.border,
                width: AppDimens.borderWidth,
              ),
            ),
            child: Icon(
              icon,
              size: 16,
              color: enabled ? AppColors.textPrimary : AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
