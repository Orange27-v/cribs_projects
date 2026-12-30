import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/map_constants.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'map_screen.dart';
import 'dart:io' show Platform;

class MapSectionWidget extends StatefulWidget {
  final MapController? controller;
  final List<Map<String, dynamic>> users;
  final Function(Map<String, dynamic> user)? onUserSelected;
  final Function(LatLng)? onMapMoved;
  final LatLng? initialCenter;

  const MapSectionWidget({
    super.key,
    this.controller,
    this.users = const [],
    this.onUserSelected,
    this.onMapMoved,
    this.initialCenter,
  });

  @override
  State<MapSectionWidget> createState() => _MapSectionWidgetState();
}

class _MapSectionWidgetState extends State<MapSectionWidget> {
  LatLng? _currentCenter;
  bool _isLoadingLocation = true;
  bool _hasLocationPermission = false;

  @override
  void initState() {
    super.initState();
    _initializeLocation();
  }

  Future<void> _initializeLocation() async {
    LocationPermission permission = LocationPermission.denied;
    bool serviceEnabled = false;
    try {
      serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (serviceEnabled) {
        permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
      }
    } catch (e) {
      debugPrint('Permission check error: $e');
    }

    final granted = serviceEnabled &&
        (permission == LocationPermission.whileInUse ||
            permission == LocationPermission.always);
    if (mounted) {
      setState(() => _hasLocationPermission = granted);
    }

    if (widget.initialCenter != null) {
      if (mounted) {
        setState(() {
          _currentCenter = widget.initialCenter;
          _isLoadingLocation = false;
        });
      }
      return;
    }

    if (!granted) {
      _useDefaultLocation();
      return;
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      if (mounted) {
        setState(() {
          _currentCenter = LatLng(position.latitude, position.longitude);
          _isLoadingLocation = false;
        });
        widget.onMapMoved?.call(_currentCenter!);
      }
    } catch (e) {
      debugPrint('Error fetching location: $e');
      _useDefaultLocation();
    }
  }

  void _useDefaultLocation() {
    if (mounted) {
      setState(() {
        _currentCenter = MapConstants.defaultCenter;
        _isLoadingLocation = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingLocation) {
      return Container(
        height: MediaQuery.sizeOf(context).height * 0.3,
        constraints: BoxConstraints(
          minHeight: Platform.isAndroid ? 250.0 : 200.0,
        ),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          border: Border.all(
            color: AppColors.border,
            width: AppDimens.borderWidth,
          ),
          borderRadius: BorderRadius.circular(AppDimens.radius),
        ),
        child: const Center(
          child: CustomLoadingIndicator(),
        ),
      );
    }

    final double mapHeight = MediaQuery.sizeOf(context).height * 0.3;
    final double minHeight = Platform.isAndroid ? 250.0 : 200.0;
    final double finalHeight = mapHeight < minHeight ? minHeight : mapHeight;

    return Container(
      height: finalHeight,
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        border: Border.all(
          color: AppColors.border,
          width: AppDimens.borderWidth,
        ),
        borderRadius: BorderRadius.circular(AppDimens.radius),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppDimens.radius),
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SizedBox(
              width: constraints.maxWidth,
              height: constraints.maxHeight,
              child: Stack(
                children: [
                  MapScreen(
                    controller: widget.controller,
                    users: widget.users,
                    onUserSelected: widget.onUserSelected,
                    onMapMoved: widget.onMapMoved,
                    initialCenter: _currentCenter!,
                    myLocationEnabled: _hasLocationPermission,
                    showCenterPin: true,
                  ),
                  if (widget.controller != null)
                    Positioned(
                      bottom: 12,
                      right: 12,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(AppDimens.radius),
                          border: Border.all(
                            color: AppColors.border,
                            width: AppDimens.borderWidth,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildMapControlIcon(
                              icon: FeatherIcons.plus,
                              onPressed: () => widget.controller!.zoomIn(),
                              hasDivider: true,
                            ),
                            _buildMapControlIcon(
                              icon: FeatherIcons.minus,
                              onPressed: () => widget.controller!.zoomOut(),
                              hasDivider: true,
                            ),
                            _buildMapControlIcon(
                              icon: FeatherIcons.crosshair,
                              onPressed: () =>
                                  widget.controller!.centerToMyLocation(),
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildMapControlIcon({
    required IconData icon,
    required VoidCallback onPressed,
    bool hasDivider = false,
    Color? color,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onPressed,
          child: Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            child: Icon(
              icon,
              color: color ?? AppColors.textSecondary,
              size: 16,
            ),
          ),
        ),
        if (hasDivider)
          Container(
            width: 22,
            height: AppDimens.borderWidth,
            color: AppColors.border,
          ),
      ],
    );
  }
}
