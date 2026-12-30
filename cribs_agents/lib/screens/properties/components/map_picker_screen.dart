import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/screens/properties/components/property_form_sections.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class MapPickerScreen extends StatefulWidget {
  const MapPickerScreen({super.key});

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  static const LatLng _initialPosition = LatLng(6.5244, 3.3792);

  LatLng _selectedPosition = _initialPosition;

  void _onTap(LatLng position) {
    setState(() => _selectedPosition = position);
  }

  @override
  Widget build(BuildContext context) {
    final hPad = AppDimens.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppHeaderBar(
        title: 'Select Location',
        subtitle: 'Tap anywhere on the map to place pin',
        actions: [
          HeaderCircleAction(
            icon: FeatherIcons.check,
            filled: true,
            tooltip: 'Confirm Location',
            onPressed: () => Navigator.of(context).pop(_selectedPosition),
          ),
        ],
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: const CameraPosition(
              target: _initialPosition,
              zoom: 15.2,
            ),
            onTap: _onTap,
            markers: {
              Marker(
                markerId: const MarkerId('selected-location'),
                position: _selectedPosition,
                infoWindow: InfoWindow(
                  title: 'Selected Location',
                  snippet: '${_selectedPosition.latitude.toStringAsFixed(4)}, '
                      '${_selectedPosition.longitude.toStringAsFixed(4)}',
                ),
                icon: BitmapDescriptor.defaultMarker,
              ),
            },
          ),
          Positioned(
            top: 12,
            left: hPad,
            right: hPad,
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.surface.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(AppDimens.radiusPill),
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
                        '${_selectedPosition.latitude.toStringAsFixed(5)}, '
                        '${_selectedPosition.longitude.toStringAsFixed(5)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: PropertyStickyBottomBar(
        child: PrimaryButton(
          text: 'Confirm Location',
          icon: const Icon(FeatherIcons.check, size: 17),
          onPressed: () => Navigator.of(context).pop(_selectedPosition),
        ),
      ),
    );
  }
}
