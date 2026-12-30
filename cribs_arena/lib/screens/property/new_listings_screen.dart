import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import 'package:cribs_arena/constants.dart';
import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/core/constants/map_constants.dart';
import 'package:cribs_arena/models/property.dart';
import 'package:cribs_arena/screens/property/widgets/property_summary_card.dart';
import 'package:cribs_arena/services/new_listing_service.dart';
import 'package:cribs_arena/services/property_service.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/shimmer_box.dart';
import 'package:cribs_arena/widgets/state_views.dart';
import 'package:cribs_arena/widgets/widgets.dart';

class NewListingsScreen extends StatefulWidget {
  final List<String> agentIds;
  final double? latitude;
  final double? longitude;

  const NewListingsScreen({
    super.key,
    this.agentIds = const [],
    this.latitude,
    this.longitude,
  });

  @override
  State<NewListingsScreen> createState() => _NewListingsScreenState();
}

class _NewListingsScreenState extends State<NewListingsScreen> {
  final PropertyService _propertyService = PropertyService();
  final NewListingService _newListingService = NewListingService();

  String _searchQuery = '';
  List<Property> _listings = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchNewListings();
  }

  @override
  void dispose() {
    _propertyService.dispose();
    _newListingService.dispose();
    super.dispose();
  }

  Future<void> _fetchNewListings() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      List<Property> listings = [];
      if (widget.agentIds.isNotEmpty) {
        final combined = <Property>[];
        for (final agentId in widget.agentIds) {
          final agentListings = await _propertyService
              .getNewPropertiesByAgentId(agentId)
              .timeout(const Duration(seconds: 15));
          combined.addAll(agentListings);
        }
        combined.sort((a, b) {
          if (a.createdAt == null && b.createdAt == null) return 0;
          if (a.createdAt == null) return 1;
          if (b.createdAt == null) return -1;
          return b.createdAt!.compareTo(a.createdAt!);
        });
        listings = combined;
      } else {
        double lat = widget.latitude ?? MapConstants.defaultCenter.latitude;
        double lon = widget.longitude ?? MapConstants.defaultCenter.longitude;

        if (widget.latitude == null || widget.longitude == null) {
          try {
            final pos = await Geolocator.getCurrentPosition(
              locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.high,
                timeLimit: Duration(seconds: 10),
              ),
            );
            lat = pos.latitude;
            lon = pos.longitude;
          } catch (_) {
            // Keep default coordinates.
          }
        }

        listings = await _newListingService
            .getNewListingsNearby(lat, lon)
            .timeout(const Duration(seconds: 15));
      }

      if (!mounted) return;
      setState(() {
        _listings = listings;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = getErrorMessage(e);
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _searchQuery.toLowerCase();
    final filtered = q.isEmpty
        ? _listings
        : _listings
            .where((p) =>
                p.title.toLowerCase().contains(q) ||
                p.location.toLowerCase().contains(q) ||
                p.type.toLowerCase().contains(q))
            .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppHeaderBar(title: 'New Listings'),
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(
              AppDimens.screenPaddingH,
              10,
              AppDimens.screenPaddingH,
              12,
            ),
            child: TextField(
              onChanged: (v) => setState(() => _searchQuery = v.trim()),
              style: AppTextStyles.bodyLarge,
              decoration: const InputDecoration(
                hintText: kSearchPropertyHint,
                prefixIcon: Icon(Icons.search_rounded, size: 20),
              ),
            ),
          ),
          const Divider(height: 0.5, thickness: 0.5),
          Expanded(
            child: _isLoading
                ? LayoutBuilder(
                    builder: (context, constraints) => GridView.builder(
                      padding: AppDimens.adaptiveScreenInsets(context),
                      itemCount: 6,
                      gridDelegate: AppDimens.responsiveGridForWidth(
                        context,
                        constraints.maxWidth -
                            (AppDimens.horizontalPadding(context) * 2),
                        minTileWidth: 170,
                        baseAspectRatio: 0.74,
                      ),
                      itemBuilder: (_, __) => const SkeletonPropertyCard(),
                    ),
                  )
                : _error != null
                    ? ErrorStateView(
                        message: _error!,
                        onRetry: _fetchNewListings,
                      )
                    : filtered.isEmpty
                        ? EmptyStateView(
                            icon: Icons.apartment_outlined,
                            title: _searchQuery.isNotEmpty
                                ? 'No matching listings'
                                : 'No new listings yet',
                            subtitle: _searchQuery.isNotEmpty
                                ? 'Try adjusting your search query.'
                                : 'New listings near you will appear here.',
                          )
                        : RefreshIndicator(
                            color: AppColors.primary,
                            onRefresh: _fetchNewListings,
                            child: LayoutBuilder(
                              builder: (context, constraints) =>
                                  GridView.builder(
                                padding: AppDimens.adaptiveScreenInsets(context),
                                itemCount: filtered.length,
                                gridDelegate: AppDimens.responsiveGridForWidth(
                                  context,
                                  constraints.maxWidth -
                                      (AppDimens.horizontalPadding(context) *
                                          2),
                                  minTileWidth: 170,
                                  baseAspectRatio: 0.74,
                                ),
                                itemBuilder: (_, i) => PropertySummaryCard(
                                  property: filtered[i],
                                  onRemove: (_) {},
                                ),
                              ),
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
