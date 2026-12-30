import 'dart:async';
import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/core/constants/map_constants.dart';
import 'package:cribs_agents/screens/agents/user_widgets/map_controls.dart';
import 'package:cribs_agents/screens/map/user_info_popup.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../constants.dart';
import '../../services/map_service.dart';
import '../map/map_screen.dart';

/// Client discovery map matching Cribs Arena's non-blocking map UX,
/// permission fallback, and Sendalli hairline chrome.
class MapHomeScreen extends StatefulWidget {
  final double initialLatitude;
  final double initialLongitude;
  final MapService? mapService;
  final Future<LatLng?> Function()? locationOverride;

  const MapHomeScreen({
    super.key,
    this.initialLatitude = 0.0,
    this.initialLongitude = 0.0,
    this.mapService,
    this.locationOverride,
  });

  @override
  State<MapHomeScreen> createState() => _MapHomeScreenState();
}

class _MapHomeScreenState extends State<MapHomeScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final MapController _mapController = MapController();
  late final MapService _mapService;
  Map<String, dynamic>? _selectedClient;

  late final AnimationController _popupAnimationController;
  late final AnimationController _closeButtonAnimationController;

  List<Map<String, dynamic>> _users = [];
  LatLng? _initialMapCenter;
  LatLng? _currentCenter;
  LatLng? _lastFetchedCenter;
  bool _hasLocationPermission = false;
  bool _isSearching = false;
  bool _isFetchingUsers = false;
  bool _showSearchThisArea = false;

  @override
  void initState() {
    super.initState();
    _mapService = widget.mapService ?? MapService();
    // Mount MapScreen immediately on fallback/stored coordinates instead of blocking on GPS.
    _initialMapCenter = _resolveFallbackCenter();
    _currentCenter = _initialMapCenter;
    _lastFetchedCenter = _initialMapCenter;

    _popupAnimationController = AnimationController(
      duration: kDuration300ms,
      vsync: this,
    );

    _closeButtonAnimationController = AnimationController(
      duration: kDuration150ms,
      vsync: this,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initLocationAndLoadUsers();
    });
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _popupAnimationController.dispose();
    _closeButtonAnimationController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_users.isNotEmpty && mounted) {
        _mapController.updateUserPositions();
      }
    }
  }

  LatLng _resolveFallbackCenter() {
    if (widget.initialLatitude != 0.0 && widget.initialLongitude != 0.0) {
      return LatLng(widget.initialLatitude, widget.initialLongitude);
    }
    return MapConstants.defaultCenter;
  }

  Future<({LatLng? position, bool permissionGranted, String? denialMessage})>
      _resolveGpsLocation({required bool requestIfDenied}) async {
    if (widget.locationOverride != null) {
      try {
        final pos = await widget.locationOverride!();
        return (
          position: pos,
          permissionGranted: pos != null,
          denialMessage: pos == null ? 'Location unavailable' : null,
        );
      } catch (_) {
        return (
          position: null,
          permissionGranted: false,
          denialMessage: 'Unable to fetch current location',
        );
      }
    }

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return (
          position: null,
          permissionGranted: false,
          denialMessage: 'Enable location services to center on your GPS',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied && requestIfDenied) {
        permission = await Geolocator.requestPermission();
      }
      final granted = permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always;
      if (!granted) {
        return (
          position: null,
          permissionGranted: false,
          denialMessage: 'Location permission denied — showing default area',
        );
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return (
        position: LatLng(pos.latitude, pos.longitude),
        permissionGranted: true,
        denialMessage: null,
      );
    } catch (e) {
      debugPrint('MapHomeScreen location fallback: $e');
      return (
        position: null,
        permissionGranted: false,
        denialMessage: 'Unable to fetch current location',
      );
    }
  }

  Future<void> _initLocationAndLoadUsers() async {
    if (!mounted) return;
    setState(() {
      _isSearching = true;
      _selectedClient = null;
    });
    _popupAnimationController.reset();

    final gps = await _resolveGpsLocation(requestIfDenied: true);
    if (!mounted) return;

    final target = gps.position ?? _resolveFallbackCenter();
    setState(() {
      _hasLocationPermission = gps.permissionGranted;
      _initialMapCenter = target;
      _currentCenter = target;
      _lastFetchedCenter = target;
    });
    if (gps.position != null) {
      _mapController.centerOnPosition(target, MapConstants.defaultZoom);
    }

    await _fetchUsers(target, isAutoFetch: false);
  }

  void _onClientSelected(Map<String, dynamic> client) {
    if (!mounted) return;
    setState(() {
      _selectedClient = client;
    });
    _popupAnimationController.forward();
  }

  void _dismissClientPopup() {
    if (!mounted) return;
    _popupAnimationController.reverse().then((_) {
      if (mounted) {
        setState(() {
          _selectedClient = null;
        });
      }
    });
  }

  void _onMapMoved(LatLng center) {
    _currentCenter = center;
    final last = _lastFetchedCenter;
    if (last != null) {
      final moved = Geolocator.distanceBetween(
        last.latitude,
        last.longitude,
        center.latitude,
        center.longitude,
      );
      final shouldShow = moved >= MapConstants.searchAreaThresholdMeters;
      if (shouldShow != _showSearchThisArea && mounted) {
        setState(() => _showSearchThisArea = shouldShow);
      }
    }
  }

  Future<void> _findNearbyClients() async {
    final target =
        _currentCenter ?? _initialMapCenter ?? _resolveFallbackCenter();
    await _fetchUsers(target, isAutoFetch: false);
  }

  Future<void> _centerOnMyLocation() async {
    final gps = await _resolveGpsLocation(requestIfDenied: true);
    if (!mounted) return;

    if (!gps.permissionGranted || gps.position == null) {
      if (gps.denialMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(gps.denialMessage!)),
        );
      }
      return;
    }

    if (!_hasLocationPermission) {
      setState(() => _hasLocationPermission = true);
    }

    final target = gps.position!;
    _mapController.centerOnPosition(target, MapConstants.defaultZoom);
    await _fetchUsers(target, isAutoFetch: false);
  }

  Future<void> _fetchUsers(LatLng center, {required bool isAutoFetch}) async {
    if (!mounted || _isFetchingUsers) return;

    _isFetchingUsers = true;
    _lastFetchedCenter = center;
    if (!isAutoFetch) {
      setState(() {
        _isSearching = true;
        _showSearchThisArea = false;
        _selectedClient = null;
      });
      _popupAnimationController.reset();
    }

    try {
      final foundUsers = await _mapService
          .getNearbyUsers(
            latitude: center.latitude,
            longitude: center.longitude,
            radius: kDefaultSearchRadius,
          )
          .timeout(
            kApiTimeout,
            onTimeout: () => throw TimeoutException('Request timed out'),
          );

      if (!mounted) return;

      if (_usersChanged(foundUsers)) {
        setState(() {
          _users = foundUsers;
          _currentCenter = center;
        });
      } else {
        _currentCenter = center;
      }

      await Future.delayed(const Duration(milliseconds: 120));
      if (mounted) {
        _mapController.refreshUsersFully();
      }
    } catch (e) {
      debugPrint('Error loading clients on map: $e');
      if (mounted && !isAutoFetch) {
        String errorMessage = 'Failed to load clients';
        if (e is TimeoutException) {
          errorMessage = 'Request timed out. Please try again.';
        } else if (e.toString().contains('Unauthorized') ||
            e.toString().contains('401')) {
          errorMessage = 'Session expired. Please log in again.';
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: AppColors.danger,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      _isFetchingUsers = false;
      if (mounted) {
        setState(() => _isSearching = false);
      }
    }
  }

  bool _usersChanged(List<Map<String, dynamic>> newUsers) {
    if (_users.length != newUsers.length) return true;
    final oldIds = _users.map((u) => u['id']?.toString() ?? '').toSet();
    final newIds = newUsers.map((u) => u['id']?.toString() ?? '').toSet();
    return !oldIds.containsAll(newIds) || !newIds.containsAll(oldIds);
  }

  @override
  Widget build(BuildContext context) {
    final mapCenter = _initialMapCenter ?? _resolveFallbackCenter();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: _initialMapCenter == null
                ? const Center(child: CustomLoadingIndicator())
                : MapScreen(
                    controller: _mapController,
                    users: _users,
                    selectedUserId: _selectedClient?['id']?.toString(),
                    onUserSelected: _onClientSelected,
                    onMapMoved: _onMapMoved,
                    initialCenter: mapCenter,
                    myLocationEnabled: _hasLocationPermission,
                    showCenterPin: false,
                  ),
          ),

          // Non-blocking top progress bar matching Cribs Arena
          if (_isSearching)
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LinearProgressIndicator(
                minHeight: 2.5,
                color: AppColors.primary,
                backgroundColor: AppColors.primaryLight,
              ),
            ),

          // Top-left nearby client count pill
          if (_initialMapCenter != null)
            Positioned(
              top: 12,
              left: 14,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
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
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _users.isNotEmpty
                            ? AppColors.success
                            : AppColors.textMuted,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      '${_users.length} ${_users.length == 1 ? 'client' : 'clients'} nearby',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Top-right "Search this area" floating pill when panned >500m
          if (_showSearchThisArea && !_isSearching)
            Positioned(
              top: 12,
              right: 14,
              child: Material(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                  onTap: _findNearbyClients,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          FeatherIcons.refreshCw,
                          color: AppColors.textInverse,
                          size: 13,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Search this area',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textInverse,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // Bottom primary CTA (hidden while client preview card is docked below)
          if (_selectedClient == null)
            Positioned(
              bottom: 16,
              left: 0,
              right: 0,
              child: AnimatedFloatingActionButton(
                onPressed: _findNearbyClients,
                isLoading: _isSearching,
                customText: 'Find Nearby Clients',
                customIcon: FeatherIcons.users,
              ),
            ),

          // Map fit, GPS center, and zoom controls sit cleanly above bottom card
          Positioned(
            bottom: _selectedClient != null ? 210 : 88,
            right: 14,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_users.isNotEmpty) ...[
                  MapIconButton(
                    icon: Icons.center_focus_strong_rounded,
                    onPressed: () => _mapController.fitToUsers(),
                  ),
                  const SizedBox(height: 6),
                ],
                MapIconButton(
                  icon: Icons.my_location_rounded,
                  onPressed: _centerOnMyLocation,
                ),
                const SizedBox(height: 6),
                MapZoomControls(
                  onZoomIn: () => _mapController.zoomIn(),
                  onZoomOut: () => _mapController.zoomOut(),
                ),
              ],
            ),
          ),

          // Cribs Arena-styled bottom client preview card when marker is tapped
          if (_selectedClient != null && !_isSearching)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: AgentInfoPopup(
                selectedAgent: _selectedClient!,
                onDismiss: _dismissClientPopup,
                popupAnimationController: _popupAnimationController,
                closeButtonAnimationController: _closeButtonAnimationController,
              ),
            ),
        ],
      ),
    );
  }
}
