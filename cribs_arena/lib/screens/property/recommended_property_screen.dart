import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import 'package:cribs_arena/constants.dart';
import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/core/constants/map_constants.dart';
import 'package:cribs_arena/models/property.dart';
import 'package:cribs_arena/screens/property/widgets/property_summary_card.dart';
import 'package:cribs_arena/services/recommended_property_service.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/shimmer_box.dart';
import 'package:cribs_arena/widgets/state_views.dart';
import 'package:cribs_arena/widgets/widgets.dart';

class RecommendedPropertyScreen extends StatefulWidget {
  const RecommendedPropertyScreen({super.key});

  @override
  State<RecommendedPropertyScreen> createState() =>
      _RecommendedPropertyScreenState();
}

class _RecommendedPropertyScreenState extends State<RecommendedPropertyScreen> {
  final RecommendedPropertyService _recommendedPropertyService =
      RecommendedPropertyService();

  String _searchQuery = '';
  List<Property> _properties = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchRecommendedProperties();
  }

  @override
  void dispose() {
    _recommendedPropertyService.dispose();
    super.dispose();
  }

  Future<void> _fetchRecommendedProperties() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    double lat = MapConstants.defaultCenter.latitude;
    double lon = MapConstants.defaultCenter.longitude;

    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (enabled) {
        final perm = await Geolocator.checkPermission();
        if (perm != LocationPermission.denied &&
            perm != LocationPermission.deniedForever) {
          final pos = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: Duration(seconds: 10),
            ),
          );
          lat = pos.latitude;
          lon = pos.longitude;
        }
      }
    } catch (_) {
      // Fallback to default Lagos coordinates.
    }

    try {
      final properties = await _recommendedPropertyService
          .getRecommendedProperties(lat, lon)
          .timeout(const Duration(seconds: 15));
      if (!mounted) return;
      setState(() {
        _properties = properties;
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
        ? _properties
        : _properties
            .where((p) =>
                p.title.toLowerCase().contains(q) ||
                p.location.toLowerCase().contains(q) ||
                p.type.toLowerCase().contains(q))
            .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppHeaderBar(title: 'Recommended Properties'),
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
                        onRetry: _fetchRecommendedProperties,
                      )
                    : filtered.isEmpty
                        ? EmptyStateView(
                            icon: Icons.home_work_outlined,
                            title: _searchQuery.isNotEmpty
                                ? 'No matching properties'
                                : 'No recommendations yet',
                            subtitle: _searchQuery.isNotEmpty
                                ? 'Try searching another location or property type.'
                                : 'Pull to refresh once new listings arrive.',
                          )
                        : RefreshIndicator(
                            color: AppColors.primary,
                            onRefresh: _fetchRecommendedProperties,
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
