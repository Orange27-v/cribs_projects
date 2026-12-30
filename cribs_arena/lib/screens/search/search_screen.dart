import 'dart:async';

import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/models/property.dart';
import 'package:cribs_arena/screens/property/widgets/property_summary_card.dart';
import 'package:cribs_arena/screens/property/widgets/property_summary_card_skeleton.dart';
import 'package:cribs_arena/screens/search/filter_bottom_sheet.dart';
import 'package:cribs_arena/screens/search/searchbar.dart';
import 'package:cribs_arena/services/property_service.dart';
import 'package:cribs_arena/utils/error_handler.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/state_views.dart';
import 'package:cribs_arena/widgets/status_badge.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Server-paginated property search & filter screen with two-tier debouncing,
/// cached remote + local auto-suggestions, recent searches, and request guards.
class SearchScreen extends StatefulWidget {
  final Map<String, dynamic>? initialFilters;
  final String? initialQuery;
  final PropertyService? propertyService;

  const SearchScreen({
    super.key,
    this.initialFilters,
    this.initialQuery,
    this.propertyService,
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const String _recentSearchesKey = 'recent_property_searches';
  static const int _maxRecentSearches = 8;
  static const List<String> _popularLocations = [
    'Lekki Phase 1',
    'Victoria Island',
    'Ikoyi',
    'Yaba',
    'Ikeja',
    'Ajah',
    'Surulere',
    'Gbagada',
    'Maryland',
    'Wuse II',
    'Maitama',
    'Abuja',
  ];
  static const List<String> _quickPropertyTypes = [
    'Apartment',
    'House',
    'Studio',
    'Commercial Space',
    'Land',
  ];

  late final TextEditingController _searchController;
  final FocusNode _searchFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  late final PropertyService _propertyService;
  late final bool _ownsPropertyService;

  List<Property> _searchResults = [];
  List<String> _recentSearches = [];
  List<SearchSuggestion> _suggestions = [];
  final Map<String, List<SearchSuggestion>> _suggestionCache = {};

  bool _isSearching = false;
  bool _isLoadingMore = false;
  bool _isLoadingSuggestions = false;
  bool _hasSearched = false;
  bool _showSuggestions = false;
  String? _error;

  int _currentPage = 1;
  int _lastPage = 1;
  int _totalResults = 0;

  int _searchRequestId = 0;
  int _suggestRequestId = 0;
  String? _lastExecutedSearchKey;

  Timer? _searchDebounceTimer;
  Timer? _suggestDebounceTimer;
  Map<String, dynamic>? _activeFilters;

  @override
  void initState() {
    super.initState();
    _ownsPropertyService = widget.propertyService == null;
    _propertyService = widget.propertyService ?? PropertyService();
    _searchController = TextEditingController(text: widget.initialQuery ?? '');
    _activeFilters = widget.initialFilters != null
        ? Map<String, dynamic>.from(widget.initialFilters!)
        : null;

    _scrollController.addListener(_onScroll);
    _searchFocusNode.addListener(_onFocusChanged);
    _loadRecentSearches();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_activeFilters != null ||
          _searchController.text.trim().isNotEmpty) {
        _performSearch(page: 1);
      } else {
        _searchFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _searchDebounceTimer?.cancel();
    _suggestDebounceTimer?.cancel();
    _searchController.dispose();
    _searchFocusNode.removeListener(_onFocusChanged);
    _searchFocusNode.dispose();
    _scrollController.dispose();
    if (_ownsPropertyService) {
      _propertyService.dispose();
    }
    super.dispose();
  }

  void _onFocusChanged() {
    if (!mounted) return;
    if (_searchFocusNode.hasFocus &&
        _searchController.text.trim().isNotEmpty &&
        !_isSearching) {
      _updateInstantSuggestions(_searchController.text);
      setState(() => _showSuggestions = true);
    }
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

  Future<void> _loadRecentSearches() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final items = prefs.getStringList(_recentSearchesKey) ?? const [];
      if (!mounted) return;
      setState(() => _recentSearches = List<String>.from(items));
    } catch (_) {}
  }

  Future<void> _saveRecentSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return;
    final updated = [
      trimmed,
      ..._recentSearches.where(
        (item) => item.toLowerCase() != trimmed.toLowerCase(),
      ),
    ].take(_maxRecentSearches).toList();

    if (mounted) {
      setState(() => _recentSearches = updated);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_recentSearchesKey, updated);
    } catch (_) {}
  }

  Future<void> _removeRecentSearch(String term) async {
    final updated = _recentSearches
        .where((item) => item.toLowerCase() != term.toLowerCase())
        .toList();
    if (mounted) {
      setState(() => _recentSearches = updated);
      _updateInstantSuggestions(_searchController.text);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_recentSearchesKey, updated);
    } catch (_) {}
  }

  Future<void> _clearRecentSearches() async {
    if (mounted) {
      setState(() => _recentSearches = []);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_recentSearchesKey);
    } catch (_) {}
  }

  void _onSearchChanged(String rawQuery) {
    _searchDebounceTimer?.cancel();
    _suggestDebounceTimer?.cancel();

    final trimmed = rawQuery.trim();
    if (trimmed.isEmpty) {
      _suggestRequestId++;
      setState(() {
        _suggestions = [];
        _isLoadingSuggestions = false;
        _showSuggestions = false;
      });
      if (_activeFilters == null) {
        _lastExecutedSearchKey = null;
        _searchRequestId++;
        setState(() {
          _searchResults = [];
          _hasSearched = false;
          _isSearching = false;
          _error = null;
        });
      } else {
        _searchDebounceTimer = Timer(const Duration(milliseconds: 280), () {
          _performSearch(page: 1);
        });
      }
      return;
    }

    _updateInstantSuggestions(trimmed);
    setState(() {
      _showSuggestions = true;
      _isSearching = true;
    });

    // Tier 1: Fast suggestion debounce (160ms)
    _suggestDebounceTimer = Timer(const Duration(milliseconds: 160), () {
      _fetchRemoteSuggestions(trimmed);
    });

    // Tier 2: Full property search debounce (380ms)
    _searchDebounceTimer = Timer(const Duration(milliseconds: 380), () {
      _performSearch(page: 1);
    });
  }

  List<SearchSuggestion> _buildLocalSuggestions(String query) {
    final q = query.trim().toLowerCase();
    final List<SearchSuggestion> scored = [];
    final Set<String> seen = {};

    void addCandidate(String text, String category) {
      final lower = text.toLowerCase();
      if (q.isNotEmpty && !lower.contains(q)) return;
      if (seen.add(lower)) {
        scored.add(SearchSuggestion(text: text, category: category));
      }
    }

    for (final recent in _recentSearches) {
      addCandidate(recent, 'recent');
    }
    for (final area in _popularLocations) {
      addCandidate(area, 'area');
    }
    for (final type in _quickPropertyTypes) {
      addCandidate(type, 'type');
    }

    // Prioritize prefix matches over substring matches within the local set
    if (q.isNotEmpty) {
      scored.sort((a, b) {
        final aPrefix = a.text.toLowerCase().startsWith(q) ? 0 : 1;
        final bPrefix = b.text.toLowerCase().startsWith(q) ? 0 : 1;
        return aPrefix.compareTo(bPrefix);
      });
    }
    return scored.take(6).toList();
  }

  void _updateInstantSuggestions(String query) {
    final trimmed = query.trim();
    final local = _buildLocalSuggestions(trimmed);
    final cachedRemote = _suggestionCache[trimmed.toLowerCase()] ?? const [];
    final merged = _mergeSuggestions(local, cachedRemote);
    if (!mounted) return;
    setState(() {
      _suggestions = merged;
    });
  }

  List<SearchSuggestion> _mergeSuggestions(
    List<SearchSuggestion> primary,
    List<SearchSuggestion> secondary,
  ) {
    final List<SearchSuggestion> merged = [];
    final Set<String> seen = {};
    for (final item in [...primary, ...secondary]) {
      final key = item.text.trim().toLowerCase();
      if (key.isEmpty || !seen.add(key)) continue;
      merged.add(item);
      if (merged.length >= 10) break;
    }
    return merged;
  }

  Future<void> _fetchRemoteSuggestions(String query) async {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty || !mounted) return;

    if (_suggestionCache.containsKey(normalized)) {
      _updateInstantSuggestions(query);
      return;
    }

    final reqId = ++_suggestRequestId;
    setState(() => _isLoadingSuggestions = true);

    try {
      final remote = await _propertyService.getSearchSuggestions(query);
      if (!mounted || reqId != _suggestRequestId) return;
      _suggestionCache[normalized] = remote;
      final local = _buildLocalSuggestions(query);
      setState(() {
        _suggestions = _mergeSuggestions(local, remote);
        _isLoadingSuggestions = false;
      });
    } catch (_) {
      if (!mounted || reqId != _suggestRequestId) return;
      setState(() => _isLoadingSuggestions = false);
    }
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

  String _buildSearchKey(String query) {
    final filters = _activeFilters;
    if (filters == null) return query;
    final keys = filters.keys.toList()..sort();
    final encoded = keys.map((k) => '$k=${filters[k]}').join('&');
    return '$query|$encoded';
  }

  Future<void> _performSearch({
    required int page,
    bool forceRefresh = false,
  }) async {
    if (!mounted) return;
    final query = _searchController.text.trim();
    if (query.isEmpty && _activeFilters == null) return;

    final isFirstPage = page == 1;
    final searchKey = _buildSearchKey(query);
    if (isFirstPage &&
        !forceRefresh &&
        searchKey == _lastExecutedSearchKey &&
        _hasSearched &&
        _error == null &&
        !_isSearching) {
      return;
    }

    final reqId = ++_searchRequestId;
    if (isFirstPage) {
      _lastExecutedSearchKey = searchKey;
    }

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
      final maxBeds = _activeFilters?['bedroomMax'] as int?;
      final maxBaths = _activeFilters?['bathroomMax'] as int?;

      final response = await _propertyService.getAllProperties(
        page: page,
        perPage: 20,
        search: query,
        listingType: _activeFilters?['transactionType'] as String?,
        propertyType: _activeFilters?['propertyType'] as String?,
        minBeds: _activeFilters?['bedroomMin'] as int?,
        maxBeds: maxBeds != null && maxBeds < 10 ? maxBeds : null,
        minBaths: _activeFilters?['bathroomMin'] as int?,
        maxBaths: maxBaths != null && maxBaths < 10 ? maxBaths : null,
        minPrice: priceBounds.min,
        maxPrice: priceBounds.max,
      );

      final pageItems = response.data.where((p) {
        if (maxBeds != null && maxBeds < 10 && p.beds > maxBeds) return false;
        if (maxBaths != null && maxBaths < 10 && p.baths > maxBaths) {
          return false;
        }
        return true;
      }).toList();

      if (!mounted || reqId != _searchRequestId) return;
      if (isFirstPage && query.isNotEmpty) {
        _saveRecentSearch(query);
      }

      setState(() {
        _currentPage = response.currentPage;
        _lastPage = response.lastPage;
        _totalResults = response.total;
        _searchResults =
            isFirstPage ? pageItems : [..._searchResults, ...pageItems];
        _isSearching = false;
        _isLoadingMore = false;
        if (isFirstPage) {
          _showSuggestions = false;
        }
      });
    } catch (e) {
      if (!mounted || reqId != _searchRequestId) return;
      setState(() {
        _error = ErrorHandler.getErrorMessage(e);
        _isSearching = false;
        _isLoadingMore = false;
        if (isFirstPage) {
          _showSuggestions = false;
        }
      });
    }
  }

  void _selectSuggestion(SearchSuggestion suggestion, {bool submit = true}) {
    _searchDebounceTimer?.cancel();
    _suggestDebounceTimer?.cancel();

    _searchController.text = suggestion.text;
    _searchController.selection =
        TextSelection.collapsed(offset: suggestion.text.length);

    if (submit) {
      _searchFocusNode.unfocus();
      setState(() => _showSuggestions = false);
      _saveRecentSearch(suggestion.text);
      _performSearch(page: 1, forceRefresh: true);
    } else {
      _updateInstantSuggestions(suggestion.text);
      setState(() => _showSuggestions = true);
      _suggestDebounceTimer = Timer(const Duration(milliseconds: 160), () {
        _fetchRemoteSuggestions(suggestion.text);
      });
    }
  }

  void _applyQuickType(String type) {
    _searchDebounceTimer?.cancel();
    _suggestDebounceTimer?.cancel();
    _searchFocusNode.unfocus();
    setState(() {
      _showSuggestions = false;
      _activeFilters = {
        ...(_activeFilters ?? const {}),
        'propertyType': type,
      };
    });
    _performSearch(page: 1, forceRefresh: true);
  }

  int get _activeFilterCount {
    final filters = _activeFilters;
    if (filters == null) return 0;
    int count = 0;
    if (filters['transactionType'] != null) count++;
    if (filters['propertyType'] != null) count++;
    if (filters['priceRange'] != null) count++;
    if ((filters['bedroomMin'] as int? ?? 0) > 0 ||
        filters['bedroomMax'] != null) {
      count++;
    }
    if ((filters['bathroomMin'] as int? ?? 0) > 0 ||
        filters['bathroomMax'] != null) {
      count++;
    }
    if (filters['furnishingStatus'] != null) count++;
    return count;
  }

  Future<void> _openFilters() async {
    _searchFocusNode.unfocus();
    final filters = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FilterBottomSheet(initialFilters: _activeFilters),
    );

    if (filters != null) {
      setState(() {
        _activeFilters = filters;
        _showSuggestions = false;
      });
      await _performSearch(page: 1, forceRefresh: true);
    }
  }

  void _removeSingleFilter(String key) {
    if (_activeFilters == null) return;
    final updated = Map<String, dynamic>.from(_activeFilters!);
    if (key == 'bedrooms') {
      updated['bedroomMin'] = 0;
      updated['bedroomMax'] = null;
    } else if (key == 'bathrooms') {
      updated['bathroomMin'] = 0;
      updated['bathroomMax'] = null;
    } else {
      updated[key] = null;
    }

    final hasRemaining = updated['transactionType'] != null ||
        updated['propertyType'] != null ||
        updated['priceRange'] != null ||
        (updated['bedroomMin'] as int? ?? 0) > 0 ||
        updated['bedroomMax'] != null ||
        (updated['bathroomMin'] as int? ?? 0) > 0 ||
        updated['bathroomMax'] != null ||
        updated['furnishingStatus'] != null;

    setState(() {
      _activeFilters = hasRemaining ? updated : null;
    });
    if (_searchController.text.trim().isNotEmpty || _activeFilters != null) {
      _performSearch(page: 1, forceRefresh: true);
    } else {
      _clearFilters();
    }
  }

  void _clearFilters() {
    _lastExecutedSearchKey = null;
    setState(() => _activeFilters = null);
    if (_searchController.text.trim().isNotEmpty) {
      _performSearch(page: 1, forceRefresh: true);
    } else {
      _searchRequestId++;
      setState(() {
        _searchResults = [];
        _hasSearched = false;
        _isSearching = false;
        _error = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = AppDimens.horizontalPadding(context);
    final filterCount = _activeFilterCount;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppHeaderBar(title: 'Search Properties'),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: EdgeInsets.fromLTRB(horizontalPad, 12, horizontalPad, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SearchBarWidget(
                  hintText: 'Search by title, area, or type',
                  controller: _searchController,
                  focusNode: _searchFocusNode,
                  enableNavigation: false,
                  showFilterIcon: true,
                  hasActiveFilters: _activeFilters != null,
                  activeFilterCount: filterCount,
                  onChanged: _onSearchChanged,
                  onClear: () => _onSearchChanged(''),
                  onSubmitted: (value) {
                    _searchDebounceTimer?.cancel();
                    _suggestDebounceTimer?.cancel();
                    _searchFocusNode.unfocus();
                    setState(() => _showSuggestions = false);
                    _performSearch(page: 1, forceRefresh: true);
                  },
                  onFilterTap: _openFilters,
                ),
                if (_activeFilters != null || _hasSearched) ...[
                  const SizedBox(height: 10),
                  _buildFilterSummaryStrip(),
                ],
              ],
            ),
          ),
          const Divider(height: 0.5, thickness: 0.5),
          Expanded(
            child: Stack(
              children: [
                _buildBodyContent(),
                if (_showSuggestions && _suggestions.isNotEmpty)
                  _buildSuggestionsOverlay(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterSummaryStrip() {
    final filters = _activeFilters;
    final chips = <Widget>[];

    if (_hasSearched && !_isSearching && _error == null) {
      chips.add(
        StatusBadge(
          text: '$_totalResults found',
          color: AppColors.primaryDark,
          backgroundColor: AppColors.primaryLight,
        ),
      );
    }

    if (filters != null) {
      void addDismissibleChip(String label, VoidCallback onRemove) {
        chips.add(
          GestureDetector(
            onTap: onRemove,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                border: Border.all(
                  color: AppColors.border,
                  width: AppDimens.borderWidth,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    FeatherIcons.x,
                    size: 12,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        );
      }

      final tx = filters['transactionType'] as String?;
      if (tx != null && tx.isNotEmpty) {
        addDismissibleChip(tx, () => _removeSingleFilter('transactionType'));
      }
      final propType = filters['propertyType'] as String?;
      if (propType != null && propType.isNotEmpty) {
        addDismissibleChip(
          propType,
          () => _removeSingleFilter('propertyType'),
        );
      }
      final price = filters['priceRange'] as String?;
      if (price != null && price.isNotEmpty) {
        addDismissibleChip(price, () => _removeSingleFilter('priceRange'));
      }
      final bedMin = filters['bedroomMin'] as int? ?? 0;
      final bedMax = filters['bedroomMax'] as int?;
      if (bedMin > 0 || bedMax != null) {
        final label =
            bedMax != null ? '$bedMin–$bedMax Beds' : '$bedMin+ Beds';
        addDismissibleChip(label, () => _removeSingleFilter('bedrooms'));
      }
      final bathMin = filters['bathroomMin'] as int? ?? 0;
      final bathMax = filters['bathroomMax'] as int?;
      if (bathMin > 0 || bathMax != null) {
        final label =
            bathMax != null ? '$bathMin–$bathMax Baths' : '$bathMin+ Baths';
        addDismissibleChip(label, () => _removeSingleFilter('bathrooms'));
      }
      final furnishing = filters['furnishingStatus'] as String?;
      if (furnishing != null && furnishing.isNotEmpty) {
        addDismissibleChip(
          furnishing,
          () => _removeSingleFilter('furnishingStatus'),
        );
      }

      chips.add(
        GestureDetector(
          onTap: _clearFilters,
          child: const StatusBadge(
            text: 'Clear all',
            color: AppColors.danger,
            backgroundColor: AppColors.dangerLight,
          ),
        ),
      );
    }

    if (chips.isEmpty) return const SizedBox.shrink();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (int i = 0; i < chips.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            chips[i],
          ],
        ],
      ),
    );
  }

  Widget _buildSuggestionsOverlay() {
    final query = _searchController.text.trim();
    return Positioned.fill(
      child: GestureDetector(
        onTap: () {
          _searchFocusNode.unfocus();
          setState(() => _showSuggestions = false);
        },
        behavior: HitTestBehavior.translucent,
        child: Align(
          alignment: Alignment.topCenter,
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.48,
            ),
            margin: EdgeInsets.fromLTRB(
              AppDimens.horizontalPadding(context),
              8,
              AppDimens.horizontalPadding(context),
              0,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
              border: Border.all(
                color: AppColors.border,
                width: AppDimens.borderWidth,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_isLoadingSuggestions)
                  const LinearProgressIndicator(
                    minHeight: 2,
                    color: AppColors.primary,
                    backgroundColor: AppColors.primaryLight,
                  ),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    itemCount: _suggestions.length,
                    separatorBuilder: (_, __) => const Divider(
                      height: 0.5,
                      thickness: 0.5,
                      indent: 48,
                    ),
                    itemBuilder: (context, index) {
                      final item = _suggestions[index];
                      return _SuggestionTile(
                        suggestion: item,
                        query: query,
                        onTap: () => _selectSuggestion(item, submit: true),
                        onFill: () => _selectSuggestion(item, submit: false),
                        onDeleteRecent: item.category == 'recent'
                            ? () => _removeRecentSearch(item.text)
                            : null,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBodyContent() {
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
        onRetry: () => _performSearch(page: 1, forceRefresh: true),
      );
    }

    if (!_hasSearched) {
      return _buildDiscoveryView();
    }

    if (_searchResults.isEmpty) {
      return EmptyStateView(
        icon: FeatherIcons.search,
        title: 'No matching properties',
        subtitle: 'Try adjusting your keywords or clearing active filters',
        actionLabel: _activeFilters != null ? 'Clear Filters' : null,
        onAction: _activeFilters != null ? _clearFilters : null,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) => RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => _performSearch(page: 1, forceRefresh: true),
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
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
      ),
    );
  }

  Widget _buildDiscoveryView() {
    return SingleChildScrollView(
      padding: AppDimens.adaptiveScreenInsets(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
              border: Border.all(
                color: AppColors.border,
                width: AppDimens.borderWidth,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    FeatherIcons.search,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Search properties', style: AppTextStyles.h3),
                      const SizedBox(height: 2),
                      Text(
                        'Enter a neighborhood, property title, or apply filters',
                        style: AppTextStyles.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (_recentSearches.isNotEmpty) ...[
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Recent searches', style: AppTextStyles.h3),
                TextButton(
                  onPressed: _clearRecentSearches,
                  child: Text(
                    'Clear',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _recentSearches.map((term) {
                return InputChip(
                  avatar: const Icon(
                    FeatherIcons.clock,
                    size: 14,
                    color: AppColors.textSecondary,
                  ),
                  label: Text(term),
                  onPressed: () => _selectSuggestion(
                    SearchSuggestion(text: term, category: 'recent'),
                    submit: true,
                  ),
                  onDeleted: () => _removeRecentSearch(term),
                  deleteIconColor: AppColors.textMuted,
                  backgroundColor: AppColors.surface,
                  side: const BorderSide(
                    color: AppColors.border,
                    width: AppDimens.borderWidth,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(AppDimens.radiusPill),
                  ),
                  labelStyle: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 22),
          Text('Popular neighborhoods', style: AppTextStyles.h3),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _popularLocations.take(8).map((area) {
              return ActionChip(
                avatar: const Icon(
                  FeatherIcons.mapPin,
                  size: 14,
                  color: AppColors.primary,
                ),
                label: Text(area),
                onPressed: () => _selectSuggestion(
                  SearchSuggestion(text: area, category: 'area'),
                  submit: true,
                ),
                backgroundColor: AppColors.surface,
                side: const BorderSide(
                  color: AppColors.border,
                  width: AppDimens.borderWidth,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                ),
                labelStyle: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 22),
          Text('Browse by property type', style: AppTextStyles.h3),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _quickPropertyTypes.map((type) {
              return ActionChip(
                avatar: const Icon(
                  FeatherIcons.home,
                  size: 14,
                  color: AppColors.primaryDark,
                ),
                label: Text(type),
                onPressed: () => _applyQuickType(type),
                backgroundColor: AppColors.primaryLight.withValues(alpha: 0.45),
                side: BorderSide(
                  color: AppColors.primary.withValues(alpha: 0.25),
                  width: AppDimens.borderWidth,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                ),
                labelStyle: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.w600,
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _SuggestionTile extends StatelessWidget {
  final SearchSuggestion suggestion;
  final String query;
  final VoidCallback onTap;
  final VoidCallback onFill;
  final VoidCallback? onDeleteRecent;

  const _SuggestionTile({
    required this.suggestion,
    required this.query,
    required this.onTap,
    required this.onFill,
    this.onDeleteRecent,
  });

  IconData _iconForCategory(String category) {
    switch (category) {
      case 'recent':
        return FeatherIcons.clock;
      case 'type':
        return FeatherIcons.grid;
      case 'listing':
        return FeatherIcons.home;
      default:
        return FeatherIcons.mapPin;
    }
  }

  String _labelForCategory(String category) {
    switch (category) {
      case 'recent':
        return 'Recent';
      case 'type':
        return 'Type';
      case 'listing':
        return 'Listing';
      default:
        return 'Area';
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Icon(
              _iconForCategory(suggestion.category),
              size: 16,
              color: suggestion.category == 'recent'
                  ? AppColors.textMuted
                  : AppColors.primary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _HighlightedSuggestionText(
                text: suggestion.text,
                query: query,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(AppDimens.radiusPill),
              ),
              child: Text(
                _labelForCategory(suggestion.category),
                style: AppTextStyles.caption.copyWith(
                  fontSize: 10.5,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 6),
            if (onDeleteRecent != null)
              IconButton(
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                padding: EdgeInsets.zero,
                icon: const Icon(
                  FeatherIcons.x,
                  size: 14,
                  color: AppColors.textMuted,
                ),
                onPressed: onDeleteRecent,
              )
            else
              IconButton(
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                padding: EdgeInsets.zero,
                icon: const Icon(
                  FeatherIcons.arrowUpLeft,
                  size: 15,
                  color: AppColors.textMuted,
                ),
                onPressed: onFill,
              ),
          ],
        ),
      ),
    );
  }
}

class _HighlightedSuggestionText extends StatelessWidget {
  final String text;
  final String query;

  const _HighlightedSuggestionText({
    required this.text,
    required this.query,
  });

  @override
  Widget build(BuildContext context) {
    final lowerText = text.toLowerCase();
    final lowerQuery = query.trim().toLowerCase();
    final idx = lowerQuery.isEmpty ? -1 : lowerText.indexOf(lowerQuery);

    if (idx < 0) {
      return Text(
        text,
        style: AppTextStyles.bodyMedium.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w500,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }

    final before = text.substring(0, idx);
    final match = text.substring(idx, idx + lowerQuery.length);
    final after = text.substring(idx + lowerQuery.length);

    return RichText(
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        style: AppTextStyles.bodyMedium.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w500,
        ),
        children: [
          if (before.isNotEmpty) TextSpan(text: before),
          TextSpan(
            text: match,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (after.isNotEmpty) TextSpan(text: after),
        ],
      ),
    );
  }
}
