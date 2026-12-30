import 'dart:async';

import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/models/property.dart';
import 'package:cribs_arena/screens/property/widgets/property_summary_card.dart';
import 'package:cribs_arena/screens/property/widgets/property_summary_card_skeleton.dart';
import 'package:cribs_arena/screens/search/filter_bottom_sheet.dart';
import 'package:cribs_arena/services/property_service.dart';
import 'package:cribs_arena/utils/error_handler.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/state_views.dart';
import 'package:cribs_arena/widgets/status_badge.dart';
import 'package:flutter/material.dart';

/// Server-paginated property search & filter screen.
class SearchScreen extends StatefulWidget {
  final Map<String, dynamic>? initialFilters;

  const SearchScreen({super.key, this.initialFilters});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final PropertyService _propertyService = PropertyService();

  List<Property> _searchResults = [];
  bool _isSearching = false;
  bool _isLoadingMore = false;
  bool _hasSearched = false;
  String? _error;

  int _currentPage = 1;
  int _lastPage = 1;
  int _totalResults = 0;

  Timer? _debounceTimer;
  Map<String, dynamic>? _activeFilters;

  @override
  void initState() {
    super.initState();
    _activeFilters = widget.initialFilters;
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_activeFilters != null) {
        _performSearch(page: 1);
      } else {
        _searchFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    _scrollController.dispose();
    _debounceTimer?.cancel();
    _propertyService.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 280 &&
        !_isSearching &&
        !_isLoadingMore &&
        _currentPage < _lastPage) {
      _performSearch(page: _currentPage + 1);
    }
  }

  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();
    setState(() {}); // Refresh clear button visibility

    if (query.trim().isEmpty && _activeFilters == null) {
      setState(() {
        _searchResults = [];
        _hasSearched = false;
        _isSearching = false;
        _error = null;
      });
      return;
    }

    setState(() => _isSearching = true);
    _debounceTimer = Timer(const Duration(milliseconds: 450), () {
      _performSearch(page: 1);
    });
  }

  ({double? min, double? max}) _parsePriceRange(String? range) {
    switch (range) {
      case 'Under 50M':
        return (min: null, max: 50000000);
      case '50M - 500M':
        return (min: 50000000, max: 500000000);
      case '500M - 5B':
        return (min: 500000000, max: 5000000000);
      case '5B+':
        return (min: 5000000000, max: null);
      case 'Under 50K/month':
        return (min: null, max: 50000);
      case '50K - 250K/month':
        return (min: 50000, max: 250000);
      case '250K - 750K/month':
        return (min: 250000, max: 750000);
      case '750K+/month':
        return (min: 750000, max: null);
      default:
        return (min: null, max: null);
    }
  }

  Future<void> _performSearch({required int page}) async {
    if (!mounted) return;
    final query = _searchController.text.trim();
    if (query.isEmpty && _activeFilters == null) return;

    final isFirstPage = page == 1;
    setState(() {
      if (isFirstPage) {
        _isSearching = true;
        _hasSearched = true;
        _error = null;
      } else {
        _isLoadingMore = true;
      }
    });

    try {
      final priceBounds =
          _parsePriceRange(_activeFilters?['priceRange'] as String?);
      final response = await _propertyService.getAllProperties(
        page: page,
        perPage: 20,
        search: query,
        listingType: _activeFilters?['transactionType'] as String?,
        propertyType: _activeFilters?['propertyType'] as String?,
        minBeds: _activeFilters?['bedroomMin'] as int?,
        minBaths: _activeFilters?['bathroomMin'] as int?,
        minPrice: priceBounds.min,
        maxPrice: priceBounds.max,
      );

      // Apply optional upper bedroom/bathroom bounds if filter specifies them
      final maxBeds = _activeFilters?['bedroomMax'] as int?;
      final maxBaths = _activeFilters?['bathroomMax'] as int?;
      final pageItems = response.data.where((p) {
        if (maxBeds != null && maxBeds < 10 && p.beds > maxBeds) return false;
        if (maxBaths != null && maxBaths < 10 && p.baths > maxBaths) {
          return false;
        }
        return true;
      }).toList();

      if (!mounted) return;
      setState(() {
        _currentPage = response.currentPage;
        _lastPage = response.lastPage;
        _totalResults = response.total;
        _searchResults =
            isFirstPage ? pageItems : [..._searchResults, ...pageItems];
        _isSearching = false;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = ErrorHandler.getErrorMessage(e);
        _isSearching = false;
        _isLoadingMore = false;
      });
    }
  }

  Future<void> _openFilters() async {
    final filters = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const FilterBottomSheet(),
    );

    if (filters != null) {
      setState(() => _activeFilters = filters);
      await _performSearch(page: 1);
    }
  }

  void _clearFilters() {
    setState(() => _activeFilters = null);
    if (_searchController.text.trim().isNotEmpty) {
      _performSearch(page: 1);
    } else {
      setState(() {
        _searchResults = [];
        _hasSearched = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppHeaderBar(title: 'Search Properties'),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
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
                      const Icon(
                        Icons.search_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          focusNode: _searchFocusNode,
                          onChanged: _onSearchChanged,
                          onSubmitted: (_) => _performSearch(page: 1),
                          style: AppTextStyles.bodyLarge,
                          decoration: InputDecoration(
                            hintText: 'Search by title, area, or type',
                            hintStyle: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textMuted,
                            ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            filled: false,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                      if (_searchController.text.isNotEmpty)
                        IconButton(
                          icon: const Icon(
                            Icons.clear_rounded,
                            color: AppColors.textMuted,
                            size: 18,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            _onSearchChanged('');
                          },
                        ),
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: _openFilters,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: _activeFilters != null
                              ? BoxDecoration(
                                  color: AppColors.primaryLight,
                                  borderRadius: BorderRadius.circular(8),
                                )
                              : null,
                          child: const Icon(
                            Icons.tune_rounded,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_activeFilters != null || _hasSearched) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      if (_hasSearched && !_isSearching && _error == null)
                        StatusBadge(
                          text: '$_totalResults found',
                          color: AppColors.primaryDark,
                          backgroundColor: AppColors.primaryLight,
                        ),
                      if (_activeFilters != null) ...[
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: _clearFilters,
                          child: const StatusBadge(
                            text: 'Filters active • Clear',
                            color: AppColors.danger,
                            backgroundColor: AppColors.dangerLight,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 0.5, thickness: 0.5),
          Expanded(child: _buildSearchResults()),
        ],
      ),
    );
  }

  Widget _buildSearchResults() {
    if (_isSearching) {
      return LayoutBuilder(
        builder: (context, constraints) => GridView.builder(
          padding: AppDimens.adaptiveScreenInsets(context),
          gridDelegate: AppDimens.responsiveGridForWidth(
            context,
            constraints.maxWidth - (AppDimens.horizontalPadding(context) * 2),
            minTileWidth: 170,
            baseAspectRatio: 0.74,
          ),
          itemCount: 6,
          itemBuilder: (_, __) => const PropertySummaryCardSkeleton(),
        ),
      );
    }

    if (_error != null) {
      return ErrorStateView(
        message: _error!,
        onRetry: () => _performSearch(page: 1),
      );
    }

    if (!_hasSearched) {
      return const EmptyStateView(
        icon: Icons.search_rounded,
        title: 'Search properties',
        subtitle: 'Enter a neighborhood, property title, or apply filters',
      );
    }

    if (_searchResults.isEmpty) {
      return EmptyStateView(
        icon: Icons.search_off_rounded,
        title: 'No matching properties',
        subtitle: 'Try adjusting your keywords or clearing active filters',
        actionLabel: _activeFilters != null ? 'Clear Filters' : null,
        onAction: _activeFilters != null ? _clearFilters : null,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) => CustomScrollView(
        controller: _scrollController,
        slivers: [
          SliverPadding(
            padding: AppDimens.adaptiveScreenInsets(context),
            sliver: SliverGrid(
              gridDelegate: AppDimens.responsiveGridForWidth(
                context,
                constraints.maxWidth -
                    (AppDimens.horizontalPadding(context) * 2),
                minTileWidth: 170,
                baseAspectRatio: 0.74,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final property = _searchResults[index];
                  return PropertySummaryCard(
                    property: property,
                    onRemove: (_) {},
                  );
                },
                childCount: _searchResults.length,
              ),
            ),
          ),
          if (_isLoadingMore)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: LoadingIndicatorView(),
              ),
            ),
        ],
      ),
    );
  }
}
