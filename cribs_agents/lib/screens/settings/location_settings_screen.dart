import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/services/location_service.dart';
import 'package:cribs_agents/utils/snackbar_helper.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flash/flash.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class LocationSettingsScreen extends StatefulWidget {
  const LocationSettingsScreen({super.key});

  @override
  State<LocationSettingsScreen> createState() => _LocationSettingsScreenState();
}

class _LocationSettingsScreenState extends State<LocationSettingsScreen> {
  GoogleMapController? _mapController;
  LatLng? _currentPosition;
  LatLng? _selectedPosition;
  bool _isLoading = true;
  bool _isSaving = false;
  final LocationService _locationService = LocationService();

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLoading = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          SnackbarHelper.showError(context, 'Location services are disabled.');
        }
        setState(() => _isLoading = false);
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            SnackbarHelper.showError(
                context, 'Location permissions are denied');
          }
          setState(() => _isLoading = false);
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          SnackbarHelper.showError(
              context, 'Location permissions are permanently denied');
        }
        setState(() => _isLoading = false);
        return;
      }

      Position position = await Geolocator.getCurrentPosition();
      setState(() {
        _currentPosition = LatLng(position.latitude, position.longitude);
        _selectedPosition = _currentPosition;
        _isLoading = false;
      });

      if (_mapController != null && _currentPosition != null) {
        _mapController!.animateCamera(
          CameraUpdate.newLatLngZoom(_currentPosition!, 15),
        );
      }
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(context, 'Error fetching location: $e');
      }
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveLocation() async {
    if (_selectedPosition == null) return;

    setState(() => _isSaving = true);
    try {
      await _locationService.updateLocation(
        latitude: _selectedPosition!.latitude,
        longitude: _selectedPosition!.longitude,
      );
      if (mounted) {
        SnackbarHelper.showSuccess(context, 'Location updated successfully',
            position: FlashPosition.bottom);
      }
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(context, 'Failed to update location: $e',
            position: FlashPosition.bottom);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const PrimaryAppBar(
        title: Text('Location Settings'),
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                if (_isLoading)
                  const Center(child: CircularProgressIndicator())
                else if (_currentPosition != null)
                  GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: _currentPosition!,
                      zoom: 15,
                    ),
                    onMapCreated: (controller) => _mapController = controller,
                    onTap: (position) {
                      setState(() => _selectedPosition = position);
                    },
                    markers: {
                      if (_selectedPosition != null)
                        Marker(
                          markerId: const MarkerId('selected_location'),
                          position: _selectedPosition!,
                          draggable: true,
                          onDragEnd: (newPosition) {
                            setState(() => _selectedPosition = newPosition);
                          },
                        ),
                    },
                    myLocationEnabled: true,
                    myLocationButtonEnabled: true,
                  )
                else
                  const Center(
                      child: Text('Unable to load map. Check permissions.')),

                // Overlay instructions
                Positioned(
                  top: 16,
                  left: 16,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppDimens.radius),
                      border: Border.all(
                        color: AppColors.border,
                        width: AppDimens.borderWidth,
                      ),
                    ),
                    child: Text(
                      'Tap on the map or drag the marker to your current business location.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(AppDimens.radiusLarge),
                topRight: Radius.circular(AppDimens.radiusLarge),
              ),
              border: Border(
                top: BorderSide(
                  color: AppColors.border,
                  width: AppDimens.borderWidth,
                ),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_selectedPosition != null) ...[
                  Row(
                    children: [
                      const Icon(
                        FeatherIcons.mapPin,
                        color: AppColors.primary,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Lat: ${_selectedPosition!.latitude.toStringAsFixed(6)}, Lon: ${_selectedPosition!.longitude.toStringAsFixed(6)}',
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
                PrimaryButton(
                  text: _isSaving ? 'Saving...' : 'Save Current Location',
                  onPressed: _isSaving || _selectedPosition == null
                      ? null
                      : _saveLocation,
                  isLoading: _isSaving,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
