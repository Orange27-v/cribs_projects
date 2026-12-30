import 'dart:async';

import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/core/constants/map_constants.dart';
import 'package:cribs_arena/core/navigation/app_navigator.dart';
import 'package:cribs_arena/exceptions/network_exception.dart';
import 'package:cribs_arena/models/agent.dart';
import 'package:cribs_arena/models/listed_property.dart';
import 'package:cribs_arena/models/property.dart';
import 'package:cribs_arena/screens/agents/all_agents_screen.dart';
import 'package:cribs_arena/screens/property/new_listings_screen.dart';
import 'package:cribs_arena/screens/property/property_details_screen.dart';
import 'package:cribs_arena/screens/property/property_list_screen.dart';
import 'package:cribs_arena/screens/property/recommended_property_screen.dart';
import 'package:cribs_arena/screens/property/widgets/property_list_item.dart';
import 'package:cribs_arena/screens/property/widgets/property_list_item_skeleton.dart';
import 'package:cribs_arena/screens/property/widgets/property_summary_card.dart';
import 'package:cribs_arena/screens/property/widgets/property_summary_card_skeleton.dart';
import 'package:cribs_arena/services/fetch_nearby_agents_services.dart';
import 'package:cribs_arena/services/new_listing_service.dart';
import 'package:cribs_arena/services/recommended_property_service.dart';
import 'package:cribs_arena/services/saved_property_service.dart';
import 'package:cribs_arena/utils/snackbar_helper.dart';
import 'package:cribs_arena/widgets/content_card.dart';
import 'package:cribs_arena/widgets/widgets.dart';
import 'package:flash/flash.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../agents/agent_card.dart';
import '../agents/agent_card_skeleton.dart';

/// Clean Sendalli-inspired discovery feed structured with modular [ContentCard] sections.
class MyFeedScreen extends StatefulWidget {
  const MyFeedScreen({super.key});

  @override
  State<MyFeedScreen> createState() => _MyFeedScreenState();
}

class _MyFeedScreenState extends State<MyFeedScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  final PageController _bannerController = PageController();
  Timer? _bannerTimer;
  int _bannerIndex = 0;

  List<Agent> _recommendedAgents = [];
  bool _loadingAgents = true;
  String _agentsError = '';

  List<Property> _recommendedProperties = [];
  bool _loadingRecommendedProperties = false;
  String? _recommendedPropertiesError;

  List<Property> _newListings = [];
  bool _loadingNewListings = false;
  String? _newListingsError;

  final Map<String, bool> _bookmarkStates = {};

  final RecommendedPropertyService _recommendedPropertyService =
      RecommendedPropertyService();
  final NewListingService _newListingService = NewListingService();
  final FetchNearbyAgentsService _fetchNearbyAgentsService =
      FetchNearbyAgentsService();
  final SavedPropertyService _savedPropertyService = SavedPropertyService();

  double _latitude = MapConstants.defaultCenter.latitude;
  double _longitude = MapConstants.defaultCenter.longitude;

  static const List<String> _bannerImages = [
    'assets/images/slider1.jpg',
    'assets/images/slider2.jpg',
    'assets/images/slider3.jpg',
  ];

  @override
  void initState() {
    super.initState();
    _startBannerAutoSlide();
    _loadAllData();
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _bannerController.dispose();
    _recommendedPropertyService.dispose();
    _newListingService.dispose();
    _savedPropertyService.dispose();
    super.dispose();
  }

  void _startBannerAutoSlide() {
    _bannerTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_bannerController.hasClients) return;
      final nextPage = (_bannerIndex + 1) % _bannerImages.length;
      _bannerController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    });
  }

  Future<void> _loadAllData({bool forceRefresh = false}) async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (enabled) {
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission != LocationPermission.denied &&
            permission != LocationPermission.deniedForever) {
          final pos = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: Duration(seconds: 10),
            ),
          );
          _latitude = pos.latitude;
          _longitude = pos.longitude;
        }
      }
    } catch (e) {
      debugPrint('MyFeedScreen using default coordinates: $e');
    }

    await Future.wait([
      _fetchRecommendedAgents(forceRefresh: forceRefresh),
      if (forceRefresh || _recommendedProperties.isEmpty)
        _fetchRecommendedProperties(_latitude, _longitude),
      if (forceRefresh || _newListings.isEmpty)
        _fetchNewListings(_latitude, _longitude),
    ]);
  }

  Future<void> _fetchRecommendedProperties(double lat, double lon) async {
    if (!mounted) return;
    if (_recommendedProperties.isEmpty) {
      setState(() {
        _loadingRecommendedProperties = true;
        _recommendedPropertiesError = null;
      });
    }
    try {
      final properties = await _recommendedPropertyService
          .getRecommendedProperties(lat, lon)
          .timeout(const Duration(seconds: 15));
      if (!mounted) return;
      setState(() {
        _recommendedProperties = properties;
        _loadingRecommendedProperties = false;
        _recommendedPropertiesError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (_recommendedProperties.isEmpty) {
          _recommendedPropertiesError = getErrorMessage(e);
        }
        _loadingRecommendedProperties = false;
      });
    }
  }

  Future<void> _fetchNewListings(double lat, double lon) async {
    if (!mounted) return;
    if (_newListings.isEmpty) {
      setState(() {
        _loadingNewListings = true;
        _newListingsError = null;
      });
    }
    try {
      final listings = await _newListingService
          .getNewListingsNearby(lat, lon)
          .timeout(const Duration(seconds: 15));
      if (!mounted) return;
      setState(() {
        _newListings = listings;
        _loadingNewListings = false;
        _newListingsError = null;
      });
      _loadBookmarkStates(listings);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (_newListings.isEmpty) {
          _newListingsError = getErrorMessage(e);
        }
        _loadingNewListings = false;
      });
    }
  }

  Future<void> _loadBookmarkStates(List<Property> properties) async {
    for (final property in properties.take(8)) {
      try {
        final isSaved =
            await _savedPropertyService.isPropertySaved(property.propertyId);
        if (mounted) {
          setState(() => _bookmarkStates[property.propertyId] = isSaved);
        }
      } catch (_) {}
    }
  }

  Future<void> _fetchRecommendedAgents({bool forceRefresh = false}) async {
    if (forceRefresh || _recommendedAgents.isEmpty) {
      if (mounted) {
        setState(() {
          _loadingAgents = true;
          _agentsError = '';
        });
      }
    }
    try {
      final agents = await _fetchNearbyAgentsService
          .getNearbyAgents()
          .timeout(const Duration(seconds: 15));
      if (!mounted) return;
      setState(() {
        _recommendedAgents = agents.take(8).toList();
        _loadingAgents = false;
        _agentsError = '';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (forceRefresh || _recommendedAgents.isEmpty) {
          _recommendedAgents = [];
          _agentsError = getErrorMessage(e);
        }
        _loadingAgents = false;
      });
    }
  }

  Future<void> _toggleBookmark(String propertyId) async {
    final current = _bookmarkStates[propertyId] ?? false;
    setState(() => _bookmarkStates[propertyId] = !current);

    try {
      if (current) {
        await _savedPropertyService.unsaveProperty(propertyId);
      } else {
        await _savedPropertyService.saveProperty(propertyId);
      }
    } on NetworkException catch (e) {
      if (!mounted) return;
      setState(() => _bookmarkStates[propertyId] = current);
      final msg = e.isAuthError
          ? 'Please log in to bookmark properties'
          : 'Failed to update bookmark';
      SnackbarHelper.showError(context, msg, position: FlashPosition.bottom);
    } catch (_) {
      if (!mounted) return;
      setState(() => _bookmarkStates[propertyId] = current);
      SnackbarHelper.showError(
        context,
        'Failed to update bookmark',
        position: FlashPosition.bottom,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => _loadAllData(forceRefresh: true),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppDimens.screenPaddingH,
            14,
            AppDimens.screenPaddingH,
            24,
          ),
          children: [
            _buildBannerCarousel(),
            const SizedBox(height: 16),
            ContentCard(
              title: 'Recommended Agents',
              badgeCount: _recommendedAgents.length,
              onViewAll: () {
                AppNavigator.push(
                  context,
                  AllAgentsScreen(
                    userLatitude: _latitude,
                    userLongitude: _longitude,
                  ),
                );
              },
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
              child: _buildAgentsSection(),
            ),
            const SizedBox(height: 14),
            ContentCard(
              title: 'Recommended Properties',
              badgeCount: _recommendedProperties.length,
              onViewAll: () {
                AppNavigator.push(context, const RecommendedPropertyScreen());
              },
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
              child: _buildRecommendedPropertiesSection(),
            ),
            const SizedBox(height: 14),
            ContentCard(
              title: 'New Listings Near You',
              badgeCount: _newListings.length,
              onViewAll: () {
                AppNavigator.push(
                  context,
                  NewListingsScreen(
                    latitude: _latitude,
                    longitude: _longitude,
                  ),
                );
              },
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
              child: _buildNewListingsSection(),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  AppNavigator.push(context, const PropertyListScreen());
                },
                icon: const Icon(Icons.grid_view_rounded, size: 18),
                label: const Text('Browse All Properties'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBannerCarousel() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimens.radius),
        border: Border.all(
          color: AppColors.border,
          width: AppDimens.borderWidth,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          SizedBox(
            height: AppDimens.mediaHeight(
              context,
              fraction: 0.21,
              minHeight: 145,
              maxHeight: 225,
            ),
            child: PageView.builder(
              controller: _bannerController,
              onPageChanged: (i) => setState(() => _bannerIndex = i),
              itemCount: _bannerImages.length,
              itemBuilder: (context, index) {
                return Image.asset(
                  _bannerImages[index],
                  fit: BoxFit.cover,
                  width: double.infinity,
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_bannerImages.length, (i) {
                final active = i == _bannerIndex;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: active ? 18 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: active ? AppColors.primary : AppColors.borderMedium,
                    borderRadius: BorderRadius.circular(3),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAgentsSection() {
    final agentWidth = AppDimens.carouselItemWidth(
      context,
      fraction: 0.42,
      minWidth: 148,
      maxWidth: 200,
    );
    final agentHeight = AppDimens.mediaHeight(
      context,
      fraction: 0.24,
      minHeight: 192,
      maxHeight: 232,
    );

    if (_loadingAgents) {
      return SizedBox(
        height: agentHeight,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: 3,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (_, __) =>
              SizedBox(width: agentWidth, child: const AgentCardSkeleton()),
        ),
      );
    }

    if (_agentsError.isNotEmpty) {
      return _InlineError(
        message: _agentsError,
        onRetry: () => _fetchRecommendedAgents(forceRefresh: true),
      );
    }

    if (_recommendedAgents.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            'No recommended agents nearby yet.',
            style: AppTextStyles.bodyMedium,
          ),
        ),
      );
    }

    return SizedBox(
      height: agentHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _recommendedAgents.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final agent = _recommendedAgents[i];
          return SizedBox(
            width: agentWidth,
            child: AgentCard(key: ValueKey('agent_${agent.id}'), agent: agent),
          );
        },
      ),
    );
  }

  Widget _buildRecommendedPropertiesSection() {
    final itemWidth = AppDimens.carouselItemWidth(
      context,
      fraction: 0.56,
      minWidth: 195,
      maxWidth: 255,
    );
    final itemHeight = AppDimens.mediaHeight(
      context,
      fraction: 0.30,
      minHeight: 236,
      maxHeight: 278,
    );

    if (_loadingRecommendedProperties) {
      return SizedBox(
        height: itemHeight,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: 3,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (_, __) => SizedBox(
            width: itemWidth,
            child: const PropertySummaryCardSkeleton(),
          ),
        ),
      );
    }

    if (_recommendedPropertiesError != null) {
      return _InlineError(
        message: _recommendedPropertiesError!,
        onRetry: () => _fetchRecommendedProperties(_latitude, _longitude),
      );
    }

    final properties = _recommendedProperties.take(8).toList();
    if (properties.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            'No recommended properties nearby yet.',
            style: AppTextStyles.bodyMedium,
          ),
        ),
      );
    }

    return SizedBox(
      height: itemHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: properties.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final property = properties[i];
          return SizedBox(
            width: itemWidth,
            child: PropertySummaryCard(
              key: ValueKey('property_${property.id}'),
              property: property,
              onRemove: (_) {},
            ),
          );
        },
      ),
    );
  }

  Widget _buildNewListingsSection() {
    final itemWidth = AppDimens.carouselItemWidth(
      context,
      fraction: 0.76,
      minWidth: 255,
      maxWidth: 340,
    );
    final itemHeight = AppDimens.mediaHeight(
      context,
      fraction: 0.16,
      minHeight: 128,
      maxHeight: 156,
    );

    if (_loadingNewListings) {
      return SizedBox(
        height: itemHeight,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: 2,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (_, __) => SizedBox(
            width: itemWidth,
            child: const PropertyListItemSkeleton(),
          ),
        ),
      );
    }

    if (_newListingsError != null) {
      return _InlineError(
        message: _newListingsError!,
        onRetry: () => _fetchNewListings(_latitude, _longitude),
      );
    }

    final listings = _newListings.take(8).toList();
    if (listings.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            'No new listings nearby yet.',
            style: AppTextStyles.bodyMedium,
          ),
        ),
      );
    }

    return SizedBox(
      height: itemHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: listings.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final listing = listings[i];
          final isBookmarked = _bookmarkStates[listing.propertyId] ?? false;
          return GestureDetector(
            onTap: () => AppNavigator.push(
              context,
              PropertyDetailsScreen(property: listing),
            ),
            child: SizedBox(
              width: itemWidth,
              child: PropertyListItem(
                key: ValueKey('listing_${listing.id}'),
                property: ListedProperty.fromProperty(
                  listing,
                  isBookmarked: isBookmarked,
                ),
                onBookmarkTap: () => _toggleBookmark(listing.propertyId),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _InlineError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          Text(
            message,
            style: AppTextStyles.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
