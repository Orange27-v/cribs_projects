import 'dart:async';
import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/models/property.dart';
import 'package:cribs_agents/screens/agents/user_widgets/searchbar.dart';
import 'package:cribs_agents/screens/plans/plans_screen.dart';
import 'package:cribs_agents/screens/properties/add_property_screen.dart';
import 'package:cribs_agents/screens/properties/components/property_card.dart';
import 'package:cribs_agents/services/plan_service.dart';
import 'package:cribs_agents/services/property_service.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/segmented_pill_bar.dart';
import 'package:cribs_agents/widgets/shimmer_box.dart';
import 'package:cribs_agents/widgets/state_views.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class PropertiesScreen extends StatefulWidget {
  final PropertyService? propertyService;
  final PlanService? planService;

  const PropertiesScreen({
    super.key,
    this.propertyService,
    this.planService,
  });

  @override
  State<PropertiesScreen> createState() => _PropertiesScreenState();
}

class _PropertiesScreenState extends State<PropertiesScreen>
    with WidgetsBindingObserver {
  late final PropertyService _propertyService;
  late final PlanService _planService;
  List<Property> _properties = [];
  List<Property> _filteredProperties = [];
  bool _isLoading = true;
  String? _errorMessage;
  String? _activePlanName;
  String? _planExpiry;
  bool _isPlanExpired = false;
  StreamSubscription<Map<String, dynamic>?>? _subscriptionStream;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _listingTypeFilter = 'All'; // All | For Rent | For Sale | Shortlet
  double? _maxPriceFilter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _propertyService = widget.propertyService ?? PropertyService();
    _planService = widget.planService ?? PlanService();
    _loadProperties();
    _setupSubscriptionStream();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _subscriptionStream?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_isLoading && mounted) {
      _loadProperties(silent: true);
    }
  }

  void _setupSubscriptionStream() {
    _subscriptionStream = PlanService.subscriptionStream.listen((data) {
      if (mounted) {
        if (data == null) {
          // Plan expired or no subscription
          setState(() {
            _activePlanName = null;
            _planExpiry = null;
            _isPlanExpired = true;
          });
        } else {
          // Check if plan is expired
          bool isExpired = false;
          if (data['end_date'] != null) {
            try {
              final endDate = DateTime.parse(data['end_date']);
              isExpired = endDate.isBefore(DateTime.now());
            } catch (e) {
              debugPrint('Error parsing end_date: $e');
            }
          }

          setState(() {
            _activePlanName = data['plan_name'];
            _isPlanExpired = isExpired;
            if (data['end_date'] != null) {
              final date = DateTime.parse(data['end_date']);
              _planExpiry = DateFormat('MMM d, yyyy').format(date);
            }
          });
        }
      }
    });
  }

  Future<void> _loadProperties({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final results = await Future.wait([
        _propertyService.getAgentProperties(),
        _planService.getCurrentSubscription(),
      ]);

      final propertyResult = results[0] as Map<String, dynamic>;
      final subscriptionData = results[1];

      if (mounted) {
        if (subscriptionData != null) {
          // Check if plan is expired
          bool isExpired = false;
          if (subscriptionData['end_date'] != null) {
            try {
              final endDate = DateTime.parse(subscriptionData['end_date']);
              isExpired = endDate.isBefore(DateTime.now());
            } catch (e) {
              debugPrint('Error parsing end_date: $e');
            }
          }

          setState(() {
            _activePlanName = subscriptionData['plan_name'];
            _isPlanExpired = isExpired;
            if (subscriptionData['end_date'] != null) {
              final date = DateTime.parse(subscriptionData['end_date']);
              _planExpiry = DateFormat('MMM d, yyyy').format(date);
            }
          });
          // Notify stream for other listeners
          PlanService.notifySubscriptionChange(
              isExpired ? null : subscriptionData);
        } else {
          setState(() {
            _activePlanName = null;
            _isPlanExpired = true;
          });
        }

        if (propertyResult['success'] == true) {
          setState(() {
            _properties = propertyResult['properties'] as List<Property>;
            _applyFilters();
            _isLoading = false;
          });
        } else if (!silent) {
          setState(() {
            _errorMessage = propertyResult['message']?.toString() ??
                'Failed to load properties';
            _filteredProperties = [];
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted && !silent) {
        setState(() {
          _errorMessage = 'Error loading properties: ${e.toString()}';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _refreshProperties() async {
    _searchController.clear();
    _searchQuery = '';
    _listingTypeFilter = 'All';
    _maxPriceFilter = null;
    await _loadProperties();
  }

  void _filterProperties(String query) {
    setState(() {
      _searchQuery = query;
      _applyFilters();
    });
  }

  void _applyFilters() {
    final q = _searchQuery.trim().toLowerCase();
    _filteredProperties = _properties.where((property) {
      final matchesQuery = q.isEmpty ||
          property.title.toLowerCase().contains(q) ||
          (property.address?.toLowerCase().contains(q) ?? false) ||
          property.location.toLowerCase().contains(q);
      final matchesListing = _listingTypeFilter == 'All' ||
          property.listingType.toLowerCase() ==
              _listingTypeFilter.toLowerCase();
      final matchesPrice =
          _maxPriceFilter == null || property.price <= _maxPriceFilter!;
      return matchesQuery && matchesListing && matchesPrice;
    }).toList();
  }

  bool get _hasActiveFilters =>
      _listingTypeFilter != 'All' || _maxPriceFilter != null;

  void _openFilterSheet() {
    String draftListing = _listingTypeFilter;
    double? draftMaxPrice = _maxPriceFilter;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final listingIdx = ['All', 'For Rent', 'For Sale']
                .indexOf(draftListing)
                .clamp(0, 2);

            return SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(AppDimens.horizontalPadding(context)),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Filter Properties', style: AppTextStyles.h3),
                        TextButton(
                          onPressed: () {
                            setSheetState(() {
                              draftListing = 'All';
                              draftMaxPrice = null;
                            });
                          },
                          child: const Text('Reset'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Listing Type',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SegmentedPillBar(
                      items: const [
                        SegmentTabItem(label: 'All'),
                        SegmentTabItem(label: 'For Rent'),
                        SegmentTabItem(label: 'For Sale'),
                      ],
                      selectedIndex: listingIdx,
                      onChanged: (idx) => setSheetState(() {
                        draftListing = ['All', 'For Rent', 'For Sale'][idx];
                      }),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Max Price',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final cap in <double?>[
                          null,
                          1000000,
                          3000000,
                          10000000,
                          50000000,
                        ])
                          ChoiceChip(
                            label: Text(
                              cap == null
                                  ? 'Any'
                                  : '≤ ₦${NumberFormat.compact().format(cap)}',
                            ),
                            selected: draftMaxPrice == cap,
                            selectedColor: AppColors.primary,
                            backgroundColor: AppColors.surfaceSubtle,
                            labelStyle: AppTextStyles.caption.copyWith(
                              color: draftMaxPrice == cap
                                  ? AppColors.textInverse
                                  : AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                            side: BorderSide(
                              color: draftMaxPrice == cap
                                  ? AppColors.primary
                                  : AppColors.border,
                              width: AppDimens.borderWidth,
                            ),
                            showCheckmark: false,
                            onSelected: (_) =>
                                setSheetState(() => draftMaxPrice = cap),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    PrimaryButton(
                      text: 'Apply Filters',
                      onPressed: () {
                        setState(() {
                          _listingTypeFilter = draftListing;
                          _maxPriceFilter = draftMaxPrice;
                          _applyFilters();
                        });
                        Navigator.pop(sheetCtx);
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final hPad = AppDimens.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: FloatingActionButton(
        heroTag: 'properties_add_fab',
        tooltip: 'Add Property',
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textInverse,
        elevation: 2,
        shape: const CircleBorder(),
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const AddPropertyScreen(),
            ),
          );
          if (result == true) {
            _refreshProperties();
          }
        },
        child: const Icon(FeatherIcons.plus, size: 22),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            AppHeaderBar(
              title: 'Properties',
              showBack: false,
              showBottomBorder: false,
              showScheduleAndNotifications: true,
              actions: [
                HeaderCircleAction(
                  icon: FeatherIcons.award,
                  tooltip: 'Subscription Plans',
                  onPressed: () async {
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const PlansScreen()),
                    );
                    if (result == true || result == null) {
                      _loadProperties();
                    }
                  },
                ),
              ],
            ),
            Container(
              color: AppColors.surface,
              padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 10),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: SearchBarWidget(
                          hintText: 'Search listings by title or area...',
                          controller: _searchController,
                          onChanged: _filterProperties,
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: _openFilterSheet,
                        borderRadius: BorderRadius.circular(24),
                        child: Container(
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: _hasActiveFilters
                                ? AppColors.primaryLight
                                : AppColors.surface,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _hasActiveFilters
                                  ? AppColors.primary
                                  : AppColors.border,
                              width: AppDimens.borderWidthMedium,
                            ),
                          ),
                          child: Icon(
                            FeatherIcons.sliders,
                            size: 18,
                            color: _hasActiveFilters
                                ? AppColors.primary
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SegmentedPillBar(
                    items: const [
                      SegmentTabItem(label: 'All'),
                      SegmentTabItem(label: 'For Sale'),
                      SegmentTabItem(label: 'For Rent'),
                    ],
                    selectedIndex: ['All', 'For Sale', 'For Rent']
                        .indexOf(_listingTypeFilter)
                        .clamp(0, 2),
                    onChanged: (idx) {
                      setState(() {
                        _listingTypeFilter =
                            ['All', 'For Sale', 'For Rent'][idx];
                        _applyFilters();
                      });
                    },
                  ),
                ],
              ),
            ),
            const Divider(height: 0.5, thickness: 0.5),
            Expanded(
              child: _isLoading
                  ? LayoutBuilder(
                      builder: (context, constraints) {
                        final cols = AppDimens.columnsForWidth(
                          constraints.maxWidth - (hPad * 2),
                          minTileWidth: 165,
                        );
                        return ListView.separated(
                          padding: EdgeInsets.all(hPad),
                          itemCount: 3,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (_, __) => _buildResponsiveRow(
                            cols: cols,
                            children: List.generate(
                              cols,
                              (_) => const SkeletonPropertyCard(),
                            ),
                          ),
                        );
                      },
                    )
                  : _errorMessage != null
                      ? ErrorStateView(
                          message: _errorMessage!,
                          onRetry: _refreshProperties,
                        )
                      : CustomRefreshIndicator(
                          onRefresh: _refreshProperties,
                          child: _buildPropertyList(_filteredProperties),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlanBanner(double hPad) {
    final bool showExpired = _isPlanExpired || _activePlanName == null;
    final Color accentColor =
        showExpired ? AppColors.danger : AppColors.primary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimens.radius),
        child: InkWell(
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PlansScreen()),
            );
            _loadProperties();
          },
          borderRadius: BorderRadius.circular(AppDimens.radius),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppDimens.radius),
              border: Border.all(
                color: AppColors.border,
                width: AppDimens.borderWidth,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: accentColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        showExpired
                            ? (_activePlanName ?? 'No Active Plan')
                            : _activePlanName!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.h4.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        showExpired
                            ? 'Plan expired'
                            : 'Valid until ${_planExpiry ?? ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption.copyWith(
                          color: showExpired
                              ? AppColors.danger
                              : AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: showExpired
                        ? AppColors.danger
                        : AppColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                    border: showExpired
                        ? null
                        : Border.all(
                            color: AppColors.border,
                            width: AppDimens.borderWidth,
                          ),
                  ),
                  child: Text(
                    showExpired ? 'Renew' : 'Manage',
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: showExpired
                          ? AppColors.textInverse
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPropertyList(List<Property> propertyList) {
    final hPad = AppDimens.horizontalPadding(context);
    final showPlan = _activePlanName != null || _isPlanExpired;
    final showSummary = _properties.isNotEmpty;

    if (propertyList.isEmpty) {
      return ListView(
        padding: EdgeInsets.fromLTRB(hPad, hPad, hPad, 92),
        children: [
          if (showPlan) _buildPlanBanner(hPad),
          if (showSummary) ...[
            _buildPortfolioSummaryStrip(),
            const SizedBox(height: 12),
          ],
          Padding(
            padding: const EdgeInsets.only(top: 32),
            child: EmptyStateView(
              icon: FeatherIcons.home,
              title: _searchQuery.isNotEmpty || _hasActiveFilters
                  ? 'No Matching Properties'
                  : 'No Properties Found',
              subtitle: _searchQuery.isNotEmpty || _hasActiveFilters
                  ? 'Try clearing your search or price filters.'
                  : 'You have not listed any properties yet. Tap + to add your first property.',
            ),
          ),
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = AppDimens.columnsForWidth(
          constraints.maxWidth - (hPad * 2),
          minTileWidth: 165,
        );
        final rowCount = (propertyList.length / cols).ceil();

        return CustomScrollView(
          slivers: [
            if (showPlan || showSummary)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (showPlan) _buildPlanBanner(hPad),
                      if (showSummary) ...[
                        _buildPortfolioSummaryStrip(),
                        const SizedBox(height: 12),
                      ],
                    ],
                  ),
                ),
              ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                hPad,
                (showPlan || showSummary) ? 0 : 12,
                hPad,
                92,
              ),
              sliver: SliverList.builder(
                itemCount: rowCount,
                itemBuilder: (context, rowIndex) {
                  final start = rowIndex * cols;
                  final end = (start + cols).clamp(0, propertyList.length);
                  final rowCards = [
                    for (int i = start; i < end; i++)
                      PropertyCard(
                        property: propertyList[i],
                        onDelete: _refreshProperties,
                      ),
                  ];
                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: rowIndex == rowCount - 1 ? 0 : 12,
                    ),
                    child: _buildResponsiveRow(cols: cols, children: rowCards),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  /// Pairs grid cards into equal-height intrinsic rows so cards wrap their
  /// natural content cleanly on every device width with zero bottom stretch.
  Widget _buildResponsiveRow({
    required int cols,
    required List<Widget> children,
  }) {
    const double spacing = 12;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < cols; i++) ...[
            if (i > 0) const SizedBox(width: spacing),
            Expanded(
              child: i < children.length ? children[i] : const SizedBox(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPortfolioSummaryStrip() {
    final total = _properties.length;
    final active =
        _properties.where((p) => p.status.toLowerCase() == 'active').length;
    final totalViews = _properties.fold<int>(0, (sum, p) => sum + p.viewCount);
    final totalLeads = _properties.fold<int>(0, (sum, p) => sum + p.leadsCount);

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        _PortfolioStatChip(
          icon: FeatherIcons.home,
          label: '$total ${total == 1 ? 'Listing' : 'Listings'}',
        ),
        _PortfolioStatChip(
          icon: FeatherIcons.checkCircle,
          label: '$active Active',
          accentColor: AppColors.success,
        ),
        _PortfolioStatChip(
          icon: FeatherIcons.eye,
          label: '$totalViews Views',
        ),
        _PortfolioStatChip(
          icon: FeatherIcons.users,
          label: '$totalLeads Leads',
        ),
      ],
    );
  }
}

class _PortfolioStatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color accentColor;

  const _PortfolioStatChip({
    required this.icon,
    required this.label,
    this.accentColor = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimens.radiusPill),
        border: Border.all(
          color: AppColors.border,
          width: AppDimens.borderWidth,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.5, color: accentColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 11.5,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
