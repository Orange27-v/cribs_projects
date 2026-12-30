import 'dart:async';

import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/models/property.dart';
import 'package:cribs_arena/screens/property/widgets/property_summary_card.dart';
import 'package:cribs_arena/screens/property/widgets/property_summary_card_skeleton.dart';
import 'package:cribs_arena/services/property_service.dart';
import 'package:cribs_arena/utils/error_handler.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/state_views.dart';
import 'package:flutter/material.dart';

/// Paginated property directory supporting both global listings and per-agent listings.
class PropertyListScreen extends StatefulWidget {
  final String? agentId;
  final String? agentName;

  const PropertyListScreen({super.key, this.agentId, this.agentName});

  @override
  State<PropertyListScreen> createState() => _PropertyListScreenState();
}

class _PropertyListScreenState extends State<PropertyListScreen> {
  final PropertyService _propertyService = PropertyService();
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  List<Property> _properties = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;

  int _currentPage = 1;
  int _lastPage = 1;
  String _searchQuery = '';
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _fetchPage(1);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scrollController.dispose();
    _searchController.dispose();
    _propertyService.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 280 &&
        !_isLoading &&
        !_isLoadingMore &&
        _currentPage < _lastPage) {
      _fetchPage(_currentPage + 1);
    }
  }

  Future<void> _fetchPage(int page) async {
    if (!mounted) return;
    final isFirst = page == 1;
    setState(() {
      if (isFirst) {
        _isLoading = true;
        _error = null;
      } else {
        _isLoadingMore = true;
      }
    });

    try {
      final response = widget.agentId != null
          ? await _propertyService.getPropertiesByAgentIdPaginated(
              widget.agentId!,
              page: page,
              perPage: 20,
            )
          : await _propertyService.getAllProperties(
              page: page,
              perPage: 20,
              search: _searchQuery,
            );

      if (!mounted) return;
      setState(() {
        _currentPage = response.currentPage;
        _lastPage = response.lastPage;
        _properties =
            isFirst ? response.data : [..._properties, ...response.data];
        _isLoading = false;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = ErrorHandler.getErrorMessage(e);
        _isLoading = false;
        _isLoadingMore = false;
      });
    }
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    setState(() => _searchQuery = query.trim());
    if (widget.agentId == null) {
      _debounce = Timer(const Duration(milliseconds: 400), () {
        _fetchPage(1);
      });
    }
  }

  List<Property> get _visibleProperties {
    if (widget.agentId == null || _searchQuery.isEmpty) {
      return _properties;
    }
    final q = _searchQuery.toLowerCase();
    return _properties
        .where((p) =>
            p.title.toLowerCase().contains(q) ||
            p.location.toLowerCase().contains(q) ||
            p.type.toLowerCase().contains(q))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final screenTitle = widget.agentId != null
        ? (widget.agentName != null
            ? 'Properties by ${widget.agentName}'
            : 'Agent Properties')
        : 'All Properties';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppHeaderBar(title: screenTitle),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Container(
              height: 44,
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
                  const Icon(Icons.search_rounded,
                      color: AppColors.primary, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: _onSearchChanged,
                      style: AppTextStyles.bodyLarge,
                      decoration: InputDecoration(
                        hintText: 'Filter properties by title or area',
                        hintStyle: AppTextStyles.bodyMedium
                            .copyWith(color: AppColors.textMuted),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  if (_searchQuery.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.clear_rounded,
                          size: 18, color: AppColors.textMuted),
                      onPressed: () {
                        _searchController.clear();
                        _onSearchChanged('');
                      },
                    ),
                ],
              ),
            ),
          ),
          const Divider(height: 0.5, thickness: 0.5),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return LayoutBuilder(
        builder: (context, constraints) => GridView.builder(
          padding: AppDimens.adaptiveScreenInsets(context),
          itemCount: 6,
          gridDelegate: AppDimens.responsiveGridForWidth(
            context,
            constraints.maxWidth - (AppDimens.horizontalPadding(context) * 2),
            minTileWidth: 170,
            baseAspectRatio: 0.74,
          ),
          itemBuilder: (_, __) => const PropertySummaryCardSkeleton(),
        ),
      );
    }

    if (_error != null) {
      return ErrorStateView(
        message: _error!,
        onRetry: () => _fetchPage(1),
      );
    }

    final items = _visibleProperties;
    if (items.isEmpty) {
      return EmptyStateView(
        icon: Icons.home_work_outlined,
        title: 'No properties found',
        subtitle: _searchQuery.isNotEmpty
            ? 'No listings matched "$_searchQuery"'
            : 'No properties listed here yet',
        actionLabel: _searchQuery.isNotEmpty ? 'Clear Search' : null,
        onAction: _searchQuery.isNotEmpty
            ? () {
                _searchController.clear();
                _onSearchChanged('');
              }
            : null,
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => _fetchPage(1),
      child: LayoutBuilder(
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
                  (context, index) => PropertySummaryCard(
                    property: items[index],
                    onRemove: (_) {},
                  ),
                  childCount: items.length,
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
}
