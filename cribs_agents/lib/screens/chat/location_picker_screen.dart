import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/screens/agents/user_widgets/map_controls.dart';
import 'package:cribs_agents/screens/properties/components/property_form_sections.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:latlong2/latlong.dart' as latlong;

class LocationPickerScreen extends StatefulWidget {
  const LocationPickerScreen({super.key});

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  GoogleMapController? _mapController;
  LatLng? _pickedLocation;
  LatLng? _currentPosition;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() => _isLoading = false);
          _showLocationError(
            'Location services are disabled. Please enable them.',
          );
        }
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            setState(() => _isLoading = false);
            _showLocationError('Location permission denied.');
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() => _isLoading = false);
          _showLocationError(
            'Location permission permanently denied. Please enable in settings.',
          );
        }
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (!mounted) return;
      setState(() {
        _currentPosition = LatLng(position.latitude, position.longitude);
        _pickedLocation = _currentPosition;
        _isLoading = false;
      });

      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(_currentPosition!, 15),
      );
    } catch (e) {
      debugPrint('Error getting location: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        _showLocationError('Failed to get current location: $e');
      }
    }
  }

  void _showLocationError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.danger,
        action: SnackBarAction(
          label: 'Retry',
          textColor: AppColors.textInverse,
          onPressed: () {
            setState(() => _isLoading = true);
            _getCurrentLocation();
          },
        ),
      ),
    );
  }

  void _confirmSelection() {
    if (_pickedLocation == null) return;
    Navigator.pop(
      context,
      latlong.LatLng(
        _pickedLocation!.latitude,
        _pickedLocation!.longitude,
      ),
    );
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hPad = AppDimens.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppHeaderBar(
        title: 'Share Location',
        subtitle: 'Tap map or drag pin to choose spot',
        actions: [
          if (_pickedLocation != null)
            HeaderCircleAction(
              icon: FeatherIcons.check,
              filled: true,
              tooltip: 'Confirm Location',
              onPressed: _confirmSelection,
            ),
        ],
      ),
      body: _currentPosition == null
          ? const Center(child: CustomLoadingIndicator())
          : Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: _currentPosition!,
                    zoom: 15,
                  ),
                  onMapCreated: (controller) {
                    _mapController = controller;
                    if (_pickedLocation == null && _currentPosition != null) {
                      setState(() => _pickedLocation = _currentPosition);
                    }
                  },
                  onTap: (position) =>
                      setState(() => _pickedLocation = position),
                  onCameraMove: (position) {
                    if (mounted) {
                      setState(() => _pickedLocation = position.target);
                    }
                  },
                  markers: _pickedLocation != null
                      ? {
                          Marker(
                            markerId: const MarkerId('selected_location'),
                            position: _pickedLocation!,
                            icon: BitmapDescriptor.defaultMarkerWithHue(
                              BitmapDescriptor.hueRed,
                            ),
                          ),
                        }
                      : const {},
                  myLocationEnabled: true,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                  mapToolbarEnabled: false,
                ),
                if (!_isLoading && _pickedLocation != null)
                  Positioned(
                    top: 12,
                    left: hPad,
                    right: hPad,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface.withValues(alpha: 0.96),
                          borderRadius:
                              BorderRadius.circular(AppDimens.radiusPill),
                          border: Border.all(
                            color: AppColors.border,
                            width: AppDimens.borderWidth,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              FeatherIcons.mapPin,
                              size: 14,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                '${_pickedLocation!.latitude.toStringAsFixed(5)}, '
                                '${_pickedLocation!.longitude.toStringAsFixed(5)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.caption.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (_isLoading)
                  Container(
                    color: Colors.black.withValues(alpha: 0.25),
                    child: const Center(child: CustomLoadingIndicator()),
                  ),
                if (!_isLoading)
                  Positioned(
                    bottom: 16,
                    right: 16,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        MapIconButton(
                          icon: Icons.my_location,
                          onPressed: () async {
                            if (_currentPosition != null) {
                              _mapController?.animateCamera(
                                CameraUpdate.newLatLngZoom(
                                  _currentPosition!,
                                  15,
                                ),
                              );
                            } else {
                              setState(() => _isLoading = true);
                              await _getCurrentLocation();
                            }
                          },
                        ),
                        const SizedBox(height: 8),
                        MapZoomControls(
                          onZoomIn: () => _mapController
                              ?.animateCamera(CameraUpdate.zoomIn()),
                          onZoomOut: () => _mapController
                              ?.animateCamera(CameraUpdate.zoomOut()),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
      bottomNavigationBar: _pickedLocation != null && !_isLoading
          ? PropertyStickyBottomBar(
              child: PrimaryButton(
                text: 'Send Location',
                icon: const Icon(FeatherIcons.send, size: 17),
                onPressed: _confirmSelection,
              ),
            )
          : null,
    );
  }
}
