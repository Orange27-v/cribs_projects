import 'dart:io';

import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/core/utils/formatters.dart';
import 'package:cribs_agents/screens/agents/user_widgets/map_controls.dart';
import 'package:cribs_agents/screens/properties/components/map_picker_screen.dart';
import 'package:cribs_agents/widgets/content_card.dart';
import 'package:cribs_agents/widgets/segmented_pill_bar.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Standard property categories offered in Add & Edit flows.
const List<String> kPropertyTypeOptions = [
  'House',
  'Apartment',
  'Duplex',
  'Mansion',
  'Bungalow',
  'Complex',
  'Rentals',
  'Others',
];

/// Standard amenities offered in Add & Edit flows.
const List<String> kPropertyAmenities = [
  'Swimming Pool',
  'Gym',
  'Parking Space',
  'Air Conditioning',
  'Balcony',
  'Security',
  'Furnished',
  'Wifi',
  'Elevator',
  'Constant Power',
  'Water',
  'Good Roads',
  'Accessible to Town',
  'Near Market',
  'Near Hospital',
  'Near Police Station',
  'Near Church',
  'Near RCCG Church',
  'Near Express Road',
];

/// Sticky bottom bar hosting primary/secondary actions safely above system insets.
class PropertyStickyBottomBar extends StatelessWidget {
  final Widget child;

  const PropertyStickyBottomBar({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final hPad = AppDimens.horizontalPadding(context);
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(
            color: AppColors.border,
            width: AppDimens.borderWidth,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 12),
          child: child,
        ),
      ),
    );
  }
}

/// Editorial 3-step studio header showing progress segments, clickable step
/// tabs, and calm step title/subtitle.
class PropertyStudioStepHeader extends StatelessWidget {
  final int currentStep;
  final int maxReachableStep;
  final List<String> stepLabels;
  final String title;
  final String subtitle;
  final ValueChanged<int> onStepTapped;

  const PropertyStudioStepHeader({
    super.key,
    required this.currentStep,
    required this.maxReachableStep,
    required this.stepLabels,
    required this.title,
    required this.subtitle,
    required this.onStepTapped,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surface,
      padding: EdgeInsets.fromLTRB(
        AppDimens.horizontalPadding(context),
        12,
        AppDimens.horizontalPadding(context),
        16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: List.generate(stepLabels.length, (idx) {
              final active = idx <= currentStep;
              return Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  height: 3.5,
                  margin: EdgeInsets.only(
                    right: idx == stepLabels.length - 1 ? 0 : 6,
                  ),
                  decoration: BoxDecoration(
                    color: active ? AppColors.primary : AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: List.generate(stepLabels.length, (idx) {
              final isCurrent = idx == currentStep;
              final isDone = idx < currentStep;
              final canTap = idx <= maxReachableStep;

              return InkWell(
                onTap: canTap ? () => onStepTapped(idx) : null,
                borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isCurrent
                        ? AppColors.primary
                        : (isDone
                            ? AppColors.primaryLight
                            : AppColors.surfaceSubtle),
                    borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                    border: isCurrent
                        ? null
                        : Border.all(
                            color: isDone
                                ? AppColors.primary.withValues(alpha: 0.28)
                                : AppColors.border,
                            width: AppDimens.borderWidth,
                          ),
                  ),
                  child: Text(
                    '${idx + 1}. ${stepLabels[idx]}',
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: isCurrent
                          ? AppColors.textInverse
                          : (isDone
                              ? AppColors.primary
                              : AppColors.textSecondary),
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: AppTextStyles.h2.copyWith(
              fontSize: 21,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Guided studio bottom controls (Back + Continue/Submit).
class PropertyStudioFooterBar extends StatelessWidget {
  final int currentStep;
  final int totalSteps;
  final String submitLabel;
  final bool isLoading;
  final VoidCallback onBack;
  final VoidCallback onNextOrSubmit;

  const PropertyStudioFooterBar({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    required this.submitLabel,
    required this.isLoading,
    required this.onBack,
    required this.onNextOrSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final isFirst = currentStep == 0;
    final isLast = currentStep >= totalSteps - 1;

    return PropertyStickyBottomBar(
      child: Row(
        children: [
          if (!isFirst) ...[
            Expanded(
              child: OutlinedActionButton(
                text: 'Back',
                borderColor: AppColors.borderMedium,
                textColor: AppColors.textPrimary,
                borderWidth: AppDimens.borderWidthMedium,
                onPressed: isLoading ? null : onBack,
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            flex: isFirst ? 1 : 2,
            child: PrimaryButton(
              text: isLast ? submitLabel : 'Continue',
              isLoading: isLast && isLoading,
              icon:
                  isLast ? null : const Icon(FeatherIcons.arrowRight, size: 17),
              onPressed: isLoading ? null : onNextOrSubmit,
            ),
          ),
        ],
      ),
    );
  }
}

/// Nelo-inspired large currency price headline input with live Naira formatting preview.
class PropertyPriceHeadlineField extends StatefulWidget {
  final TextEditingController controller;
  final String listingType;

  const PropertyPriceHeadlineField({
    super.key,
    required this.controller,
    required this.listingType,
  });

  @override
  State<PropertyPriceHeadlineField> createState() =>
      _PropertyPriceHeadlineFieldState();
}

class _PropertyPriceHeadlineFieldState
    extends State<PropertyPriceHeadlineField> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final cleaned = widget.controller.text.replaceAll(',', '').trim();
    final parsed = double.tryParse(cleaned);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
        border: Border.all(
          color: AppColors.border,
          width: AppDimens.borderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.listingType == 'For Rent'
                ? 'Annual Rent Price (₦)'
                : 'Asking Sale Price (₦)',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                '₦',
                style: AppTextStyles.displayLarge.copyWith(
                  fontSize: 28,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  keyboardType: TextInputType.number,
                  style: AppTextStyles.displayLarge.copyWith(
                    fontSize: 28,
                    color: AppColors.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  decoration: InputDecoration(
                    hintText: '0',
                    hintStyle: AppTextStyles.displayLarge.copyWith(
                      fontSize: 28,
                      color: AppColors.borderMedium,
                    ),
                    isDense: true,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 0.5, thickness: 0.5),
          const SizedBox(height: 8),
          Text(
            parsed != null && parsed > 0
                ? 'Listed at ${AppFormatters.formatNaira(parsed)}'
                : 'Enter a whole number amount (no commas needed)',
            style: AppTextStyles.caption.copyWith(
              color: parsed != null && parsed > 0
                  ? AppColors.primary
                  : AppColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Clean For Sale / For Rent segmented selector inside a ContentCard.
class PropertyListingTypeCard extends StatelessWidget {
  final bool isForSale;
  final ValueChanged<bool> onChanged;

  const PropertyListingTypeCard({
    super.key,
    required this.isForSale,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ContentCard(
      title: 'Listing Type',
      child: SegmentedPillBar(
        selectedIndex: isForSale ? 0 : 1,
        items: const [
          SegmentTabItem(
            label: 'For Sale',
            icon: FeatherIcons.tag,
          ),
          SegmentTabItem(
            label: 'For Rent',
            icon: FeatherIcons.fileText,
          ),
        ],
        onChanged: (index) => onChanged(index == 0),
      ),
    );
  }
}

/// Responsive pill selector for choosing property category.
class PropertyTypeSelector extends StatelessWidget {
  final String selectedType;
  final ValueChanged<String> onSelected;

  const PropertyTypeSelector({
    super.key,
    required this.selectedType,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final options = kPropertyTypeOptions.contains(selectedType)
        ? kPropertyTypeOptions
        : [...kPropertyTypeOptions, selectedType];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Property Category',
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options.map((type) {
            final isSelected = type == selectedType;
            return InkWell(
              onTap: () => onSelected(type),
              borderRadius: BorderRadius.circular(AppDimens.radiusPill),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color:
                      isSelected ? AppColors.primary : AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.border,
                    width: AppDimens.borderWidth,
                  ),
                ),
                child: Text(
                  type,
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: isSelected
                        ? AppColors.textInverse
                        : AppColors.textPrimary,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

/// Item descriptor for room/feature counter steppers.
class RoomCounterItem {
  final String label;
  final int value;
  final IconData icon;
  final ValueChanged<int> onChanged;

  const RoomCounterItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.onChanged,
  });
}

/// Responsive multi-column grid of room stepper cards using intrinsic heights.
class PropertyRoomStepperGrid extends StatelessWidget {
  final List<RoomCounterItem> items;

  const PropertyRoomStepperGrid({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 10.0;
        final columns = AppDimens.columnsForWidth(
          constraints.maxWidth,
          minTileWidth: 145,
          minColumns: 2,
          maxColumns: 3,
        );
        final tileWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: items.map((item) {
            return SizedBox(
              width: tileWidth,
              child: _RoomStepperCard(item: item),
            );
          }).toList(),
        );
      },
    );
  }
}

class _RoomStepperCard extends StatelessWidget {
  final RoomCounterItem item;

  const _RoomStepperCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(AppDimens.radius),
        border: Border.all(
          color: AppColors.border,
          width: AppDimens.borderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(item.icon, size: 15, color: AppColors.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  item.label,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _StepperCircleButton(
                icon: FeatherIcons.minus,
                isPrimary: false,
                enabled: item.value > 0,
                onTap: () =>
                    item.onChanged(item.value > 0 ? item.value - 1 : 0),
              ),
              Flexible(
                child: Text(
                  '${item.value}',
                  style: AppTextStyles.h3.copyWith(
                    fontSize: 18,
                    color: AppColors.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              _StepperCircleButton(
                icon: FeatherIcons.plus,
                isPrimary: true,
                enabled: true,
                onTap: () => item.onChanged(item.value + 1),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepperCircleButton extends StatelessWidget {
  final IconData icon;
  final bool isPrimary;
  final bool enabled;
  final VoidCallback onTap;

  const _StepperCircleButton({
    required this.icon,
    required this.isPrimary,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: isPrimary
              ? AppColors.primary
              : (enabled ? AppColors.surface : AppColors.surfaceMuted),
          shape: BoxShape.circle,
          border: isPrimary
              ? null
              : Border.all(
                  color: AppColors.border,
                  width: AppDimens.borderWidth,
                ),
        ),
        child: Icon(
          icon,
          size: 14,
          color: isPrimary
              ? AppColors.textInverse
              : (enabled ? AppColors.textPrimary : AppColors.textMuted),
        ),
      ),
    );
  }
}

/// Interactive amenity selector inside a ContentCard with flexible overflow protection.
class PropertyAmenitiesCard extends StatelessWidget {
  final Set<String> selectedAmenities;
  final ValueChanged<String> onToggleAmenity;

  const PropertyAmenitiesCard({
    super.key,
    required this.selectedAmenities,
    required this.onToggleAmenity,
  });

  @override
  Widget build(BuildContext context) {
    return ContentCard(
      title: 'Amenities',
      headerActions: selectedAmenities.isNotEmpty
          ? [
              Text(
                '${selectedAmenities.length} selected',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ]
          : null,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: kPropertyAmenities.map((amenity) {
          final isSelected = selectedAmenities.contains(amenity);
          return InkWell(
            onTap: () => onToggleAmenity(amenity),
            borderRadius: BorderRadius.circular(AppDimens.radiusPill),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primaryLight
                    : AppColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                border: Border.all(
                  color: isSelected ? AppColors.primary : AppColors.border,
                  width: AppDimens.borderWidth,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isSelected) ...[
                    const Icon(
                      FeatherIcons.check,
                      size: 14,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      amenity,
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 12.5,
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.textPrimary,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Embedded map pin picker with adaptive height and optional full-screen handoff.
class PropertyMapLocationPicker extends StatelessWidget {
  final LatLng initialPosition;
  final LatLng? selectedLocation;
  final ValueChanged<GoogleMapController> onMapCreated;
  final ValueChanged<LatLng> onLocationChanged;
  final ValueChanged<LatLng>? onFullMapPicked;
  final VoidCallback onRecenter;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;

  const PropertyMapLocationPicker({
    super.key,
    required this.initialPosition,
    required this.selectedLocation,
    required this.onMapCreated,
    required this.onLocationChanged,
    this.onFullMapPicked,
    required this.onRecenter,
    required this.onZoomIn,
    required this.onZoomOut,
  });

  @override
  Widget build(BuildContext context) {
    final mapHeight =
        (MediaQuery.sizeOf(context).height * 0.26).clamp(200.0, 290.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Pin Location on Map',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () async {
                final picked = await Navigator.push<LatLng>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const MapPickerScreen(),
                  ),
                );
                if (picked != null) {
                  (onFullMapPicked ?? onLocationChanged)(picked);
                }
              },
              style: TextButton.styleFrom(
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              ),
              icon: const Icon(
                FeatherIcons.maximize2,
                size: 13,
                color: AppColors.primary,
              ),
              label: Text(
                'Full Map',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: mapHeight,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimens.radius),
            border: Border.all(
              color: AppColors.border,
              width: AppDimens.borderWidth,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppDimens.radius),
            child: Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: selectedLocation ?? initialPosition,
                    zoom: 15.2,
                  ),
                  onMapCreated: onMapCreated,
                  onCameraMove: (position) =>
                      onLocationChanged(position.target),
                  zoomControlsEnabled: false,
                  myLocationButtonEnabled: false,
                  myLocationEnabled: true,
                  gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
                    Factory<EagerGestureRecognizer>(
                      () => EagerGestureRecognizer(),
                    ),
                  },
                ),
                const Center(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 34),
                    child: Icon(
                      Icons.location_pin,
                      color: AppColors.danger,
                      size: 38,
                    ),
                  ),
                ),
                Positioned(
                  bottom: 12,
                  right: 12,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      MapIconButton(
                        icon: Icons.my_location_rounded,
                        onPressed: onRecenter,
                      ),
                      const SizedBox(height: 8),
                      MapZoomControls(
                        onZoomIn: onZoomIn,
                        onZoomOut: onZoomOut,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (selectedLocation != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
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
                  size: 12,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Lat ${selectedLocation!.latitude.toStringAsFixed(5)}, '
                    'Lon ${selectedLocation!.longitude.toStringAsFixed(5)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Editorial photo dropzone + responsive grid with Cover badge on the lead photo.
class PropertyImageUploadCard extends StatelessWidget {
  final List<String> existingImages;
  final List<File> newImages;
  final int maxImages;
  final VoidCallback onAddImages;
  final ValueChanged<int>? onRemoveExisting;
  final ValueChanged<int> onRemoveNew;

  const PropertyImageUploadCard({
    super.key,
    this.existingImages = const [],
    required this.newImages,
    this.maxImages = 5,
    required this.onAddImages,
    this.onRemoveExisting,
    required this.onRemoveNew,
  });

  @override
  Widget build(BuildContext context) {
    final totalCount = existingImages.length + newImages.length;

    return ContentCard(
      title: 'Property Photos',
      headerActions: [
        Text(
          '$totalCount / $maxImages photos',
          style: AppTextStyles.caption.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
      child: totalCount == 0
          ? _HeroPhotoDropzone(maxImages: maxImages, onTap: onAddImages)
          : LayoutBuilder(
              builder: (context, constraints) {
                const spacing = 10.0;
                final columns = AppDimens.columnsForWidth(
                  constraints.maxWidth,
                  minTileWidth: 130,
                  minColumns: 2,
                  maxColumns: 5,
                );
                final tileSize =
                    (constraints.maxWidth - spacing * (columns - 1)) / columns;
                final itemCount = totalCount + (totalCount < maxImages ? 1 : 0);

                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: List.generate(itemCount, (index) {
                    if (index == totalCount) {
                      return SizedBox(
                        width: tileSize,
                        height: tileSize,
                        child: _AddImageTile(onTap: onAddImages),
                      );
                    }

                    if (index < existingImages.length) {
                      final imgUrl = AppFormatters.resolveStorageUrl(
                        existingImages[index],
                        isProperty: true,
                      );
                      return SizedBox(
                        width: tileSize,
                        height: tileSize,
                        child: _ImagePreviewTile(
                          image: getResolvedImageProvider(
                            imgUrl,
                            isProperty: true,
                          ),
                          isCover: index == 0,
                          onRemove: () => onRemoveExisting?.call(index),
                        ),
                      );
                    }

                    final newIdx = index - existingImages.length;
                    return SizedBox(
                      width: tileSize,
                      height: tileSize,
                      child: _ImagePreviewTile(
                        image: FileImage(newImages[newIdx]),
                        isCover: index == 0,
                        onRemove: () => onRemoveNew(newIdx),
                      ),
                    );
                  }),
                );
              },
            ),
    );
  }
}

class _HeroPhotoDropzone extends StatelessWidget {
  final int maxImages;
  final VoidCallback onTap;

  const _HeroPhotoDropzone({required this.maxImages, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppDimens.radius),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        decoration: BoxDecoration(
          color: AppColors.primaryLight.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(AppDimens.radius),
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.3),
            width: AppDimens.borderWidthMedium,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                FeatherIcons.camera,
                size: 24,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Upload Property Photos',
              style: AppTextStyles.h4.copyWith(
                color: AppColors.primary,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Add up to $maxImages crisp photos (JPG or PNG). First image becomes Cover.',
              textAlign: TextAlign.center,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ImagePreviewTile extends StatelessWidget {
  final ImageProvider image;
  final bool isCover;
  final VoidCallback onRemove;

  const _ImagePreviewTile({
    required this.image,
    required this.isCover,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimens.radius),
            border: Border.all(
              color: AppColors.border,
              width: AppDimens.borderWidth,
            ),
            image: DecorationImage(image: image, fit: BoxFit.cover),
          ),
        ),
        if (isCover)
          Positioned(
            top: 6,
            left: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(AppDimens.radiusPill),
              ),
              child: Text(
                'Cover',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textInverse,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        Positioned(
          top: 6,
          right: 6,
          child: InkWell(
            onTap: onRemove,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.68),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                FeatherIcons.x,
                size: 13,
                color: AppColors.textInverse,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AddImageTile extends StatelessWidget {
  final VoidCallback onTap;

  const _AddImageTile({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppDimens.radius),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.primaryLight.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(AppDimens.radius),
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.35),
            width: AppDimens.borderWidthMedium,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                FeatherIcons.plus,
                size: 20,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Add Photo',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
