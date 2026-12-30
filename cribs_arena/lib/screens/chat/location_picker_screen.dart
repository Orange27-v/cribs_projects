import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/core/constants/map_constants.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/content_card.dart';
import 'package:cribs_arena/widgets/widgets.dart';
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
  LatLng _pickedLocation = MapConstants.defaultCenter;
  LatLng? _currentPosition;
  bool _isLoading = true;
  String? _locationNotice;

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    setState(() {
      _isLoading = true;
      _locationNotice = null;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _locationNotice =
                'Location services are disabled. Tap the map to choose a spot.';
          });
        }
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            setState(() {
              _isLoading = false;
              _locationNotice =
                  'Location permission denied. Tap the map to choose a spot.';
            });
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _locationNotice =
                'Location permission permanently denied. Tap the map to drop a pin.';
          });
        }
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (!mounted) return;
      final current = LatLng(position.latitude, position.longitude);
      setState(() {
        _currentPosition = current;
        _pickedLocation = current;
        _isLoading = false;
      });

      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(current, MapConstants.focusedZoom),
      );
    } catch (e) {
      debugPrint('Error getting location: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _locationNotice = 'Tap anywhere on the map to adjust the pin.';
        });
      }
    }
  }

  String _formatCoordinates(LatLng coords) =>
      '${coords.latitude.toStringAsFixed(5)}, ${coords.longitude.toStringAsFixed(5)}';

  String _calculateDistance() {
    if (_currentPosition == null) return '';
    const distCalc = latlong.Distance();
    final meters = distCalc(
      latlong.LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
      latlong.LatLng(_pickedLocation.latitude, _pickedLocation.longitude),
    );
    if (meters < 1000) {
      return '${meters.toStringAsFixed(0)} m from current position';
    }
    return '${(meters / 1000).toStringAsFixed(2)} km from current position';
  }

  void _centerOnCurrentLocation() {
    if (_currentPosition == null) {
      _getCurrentLocation();
      return;
    }
    setState(() => _pickedLocation = _currentPosition!);
    _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(_currentPosition!, MapConstants.focusedZoom),
    );
  }

  void _confirmSelection() {
    Navigator.of(context).pop(_pickedLocation);
  }

  @override
  Widget build(BuildContext context) {
    final distanceLabel = _calculateDistance();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          AppHeaderBar(
            title: 'Pick Location',
            actions: [
              TextButton.icon(
                onPressed: _confirmSelection,
                icon: const Icon(FeatherIcons.check, size: 17),
                label: const Text('Send'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                ),
              ),
            ],
          ),
          Expanded(
            child: Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: _pickedLocation,
                    zoom: MapConstants.defaultZoom,
                  ),
                  onMapCreated: (controller) => _mapController = controller,
                  onTap: (position) =>
                      setState(() => _pickedLocation = position),
                  markers: {
                    Marker(
                      markerId: const MarkerId('selected_location'),
                      position: _pickedLocation,
                      draggable: true,
                      onDragEnd: (newPosition) =>
                          setState(() => _pickedLocation = newPosition),
                    ),
                  },
                  myLocationEnabled: _currentPosition != null,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                  mapToolbarEnabled: false,
                ),

                // Top notice pill
                Positioned(
                  top: 12,
                  left: 16,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.96),
                      borderRadius: BorderRadius.circular(AppDimens.radius),
                      border: Border.all(
                        color: AppColors.border,
                        width: AppDimens.borderWidth,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          FeatherIcons.info,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _locationNotice ??
                                'Tap map or drag pin to set meeting location',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        if (_locationNotice != null)
                          TextButton(
                            onPressed: _getCurrentLocation,
                            style: TextButton.styleFrom(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                              visualDensity: VisualDensity.compact,
                            ),
                            child: const Text('Retry'),
                          ),
                      ],
                    ),
                  ),
                ),

                // Map zoom & center controls
                Positioned(
                  right: 16,
                  bottom: 168,
                  child: Column(
                    children: [
                      _MapControlButton(
                        icon: FeatherIcons.crosshair,
                        onTap: _centerOnCurrentLocation,
                      ),
                      const SizedBox(height: 8),
                      _MapControlButton(
                        icon: FeatherIcons.plus,
                        onTap: () =>
                            _mapController?.animateCamera(CameraUpdate.zoomIn()),
                      ),
                      const SizedBox(height: 8),
                      _MapControlButton(
                        icon: FeatherIcons.minus,
                        onTap: () =>
                            _mapController?.animateCamera(CameraUpdate.zoomOut()),
                      ),
                    ],
                  ),
                ),

                // Bottom selected coordinate summary & Send CTA
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 20,
                  child: ContentCard(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(
                                    AppDimens.radiusSmall),
                              ),
                              child: const Icon(
                                FeatherIcons.mapPin,
                                size: 18,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Selected Pin',
                                    style: AppTextStyles.h3
                                        .copyWith(fontSize: 14.5),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _formatCoordinates(_pickedLocation),
                                    style: AppTextStyles.bodySmall.copyWith(
                                        color: AppColors.textSecondary),
                                  ),
                                  if (distanceLabel.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      distanceLabel,
                                      style: AppTextStyles.caption.copyWith(
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          onPressed: _confirmSelection,
                          icon: const Icon(FeatherIcons.send, size: 16),
                          label: const Text('Send Location'),
                        ),
                      ],
                    ),
                  ),
                ),

                if (_isLoading)
                  Positioned.fill(
                    child: Container(
                      color: AppColors.surface.withValues(alpha: 0.55),
                      child: const Center(child: CustomLoadingIndicator()),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MapControlButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _MapControlButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(
          color: AppColors.border,
          width: AppDimens.borderWidth,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, size: 18, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}
