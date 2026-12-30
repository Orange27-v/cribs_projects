import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/core/utils/formatters.dart';
import 'package:cribs_agents/models/property.dart';
import 'package:cribs_agents/screens/properties/components/property_form_sections.dart';
import 'package:cribs_agents/screens/properties/edit_property_screen.dart';
import 'package:cribs_agents/services/property_service.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/app_network_image.dart';
import 'package:cribs_agents/widgets/full_screen_image_viewer.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Calm, editorial agent property showcase with full-bleed gallery, whitespace
/// typography hierarchy, architectural specs, inline telemetry, and sticky CTA bar.
class ViewPropertyScreen extends StatefulWidget {
  final Property property;
  final PropertyService? propertyService;

  const ViewPropertyScreen({
    super.key,
    required this.property,
    this.propertyService,
  });

  @override
  State<ViewPropertyScreen> createState() => _ViewPropertyScreenState();
}

class _ViewPropertyScreenState extends State<ViewPropertyScreen> {
  final PageController _pageController = PageController();
  late final PropertyService _propertyService;
  late Property _property;

  int _currentPage = 0;
  bool _isDescriptionExpanded = false;
  bool _isDeleting = false;

  List<String> get _propertyImages => _property.images ?? const [];

  @override
  void initState() {
    super.initState();
    _property = widget.property;
    _propertyService = widget.propertyService ?? PropertyService();
    _refreshLiveProperty();
  }

  /// Pull fresh tracking counters (views, inspections, leads) from the backend
  /// without blocking initial render.
  Future<void> _refreshLiveProperty() async {
    try {
      final result = await _propertyService.getProperty(
        _property.propertyId.toString(),
      );
      if (!mounted) return;
      final refreshed = result['property'];
      if (result['success'] == true && refreshed is Property) {
        setState(() => _property = refreshed);
      }
    } catch (_) {
      // Keep passed-in property snapshot on offline/test paths.
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _openGallery() {
    FullScreenImageViewer.openOrToast(
      context,
      images: _propertyImages,
      initialIndex: _currentPage,
      propertyTitle: _property.title,
    );
  }

  Future<void> _openEditScreen() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditPropertyScreen(property: _property),
      ),
    );
    if (!mounted) return;
    if (result == true) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _openCoordinatesInMaps(double lat, double lon) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$lat,$lon',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _confirmAndDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) {
        return CustomAlertDialog(
          title: Text(
            'Delete Property',
            style: AppTextStyles.h3.copyWith(fontSize: 18),
          ),
          content: Text(
            'Are you sure you want to delete "${_property.title}"? This action cannot be undone.',
            style: AppTextStyles.bodyMedium,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: Text(
                'Cancel',
                style:
                    AppTextStyles.button.copyWith(color: AppColors.textMuted),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              child: Text(
                'Delete',
                style: AppTextStyles.button.copyWith(color: AppColors.danger),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;
    setState(() => _isDeleting = true);

    try {
      final result = await _propertyService.deleteProperty(
        _property.propertyId.toString(),
      );
      if (!mounted) return;
      setState(() => _isDeleting = false);

      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Property deleted successfully'),
            backgroundColor: AppColors.primary,
          ),
        );
        Navigator.of(context).pop(true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result['message']?.toString() ?? 'Failed to delete property',
            ),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error deleting property: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _property;
    final hPad = AppDimens.horizontalPadding(context);
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 600;
    final listingLabel =
        p.listingType.isNotEmpty ? p.listingType : 'Listed Property';
    final typeLabel = p.type.isNotEmpty ? p.type : 'Property';

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppHeaderBar(
        title: 'Property Details',
        subtitle: '$listingLabel • $typeLabel',
        actions: [
          HeaderCircleAction(
            icon: FeatherIcons.edit2,
            tooltip: 'Edit Property',
            onPressed: _openEditScreen,
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.only(bottom: 28),
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              isWide ? hPad : 0,
              isWide ? 16 : 0,
              isWide ? hPad : 0,
              0,
            ),
            child: _buildHeroGallery(p, rounded: isWide),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(hPad, 20, hPad, 0),
            child: _buildEditorialHeader(p),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: hPad),
            child: _buildArchitecturalSpecsBand(p),
          ),
          const SizedBox(height: 20),
          const Divider(height: 0.5, thickness: 0.5),
          Padding(
            padding: EdgeInsets.fromLTRB(hPad, 20, hPad, 20),
            child: _buildPerformanceSection(p),
          ),
          const Divider(height: 0.5, thickness: 0.5),
          Padding(
            padding: EdgeInsets.fromLTRB(hPad, 20, hPad, 20),
            child: _buildAboutSection(p),
          ),
          if (p.amenities != null && p.amenities!.isNotEmpty) ...[
            const Divider(height: 0.5, thickness: 0.5),
            Padding(
              padding: EdgeInsets.fromLTRB(hPad, 20, hPad, 20),
              child: _buildAmenitiesSection(p.amenities!),
            ),
          ],
          if (p.latitude != null && p.longitude != null) ...[
            const Divider(height: 0.5, thickness: 0.5),
            Padding(
              padding: EdgeInsets.fromLTRB(hPad, 20, hPad, 8),
              child: _buildLocationSection(p),
            ),
          ],
        ],
      ),
      bottomNavigationBar: PropertyStickyBottomBar(
        child: Row(
          children: [
            Expanded(
              child: OutlinedActionButton(
                text: _isDeleting ? 'Deleting...' : 'Delete',
                icon: FeatherIcons.trash2,
                borderColor: AppColors.borderMedium,
                textColor: AppColors.danger,
                borderWidth: AppDimens.borderWidthMedium,
                onPressed: _isDeleting ? null : _confirmAndDelete,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: PrimaryButton(
                text: 'Edit Property',
                icon: const Icon(FeatherIcons.edit2, size: 17),
                onPressed: _isDeleting ? null : _openEditScreen,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroGallery(Property p, {required bool rounded}) {
    final hasMultiple = _propertyImages.length > 1;
    final hasImages = _propertyImages.isNotEmpty;
    final isForSale = p.listingType.toLowerCase().contains('sale');

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 360),
      child: AspectRatio(
        aspectRatio: 16 / 10,
        child: ClipRRect(
          borderRadius: rounded ? BorderRadius.circular(18) : BorderRadius.zero,
          child: Container(
            color: AppColors.surfaceMuted,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (!hasImages)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _openGallery,
                    child: const AppNetworkImage(
                      imagePath: null,
                      isProperty: true,
                    ),
                  )
                else
                  PageView.builder(
                    controller: _pageController,
                    onPageChanged: (index) =>
                        setState(() => _currentPage = index),
                    itemCount: _propertyImages.length,
                    itemBuilder: (_, index) {
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _openGallery,
                        child: AppNetworkImage(
                          imagePath: _propertyImages[index],
                          isProperty: true,
                        ),
                      );
                    },
                  ),
                Positioned(
                  top: 14,
                  left: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: isForSale
                          ? AppColors.primary
                          : Colors.black.withValues(alpha: 0.62),
                      borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                    ),
                    child: Text(
                      p.listingType.isNotEmpty ? p.listingType : 'Listed',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textInverse,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                if (hasMultiple)
                  Positioned(
                    top: 14,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.58),
                        borderRadius:
                            BorderRadius.circular(AppDimens.radiusPill),
                      ),
                      child: Text(
                        '${_currentPage + 1}/${_propertyImages.length}',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textInverse,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                if (hasImages)
                  Positioned(
                    bottom: 12,
                    right: 14,
                    child: InkWell(
                      onTap: _openGallery,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          FeatherIcons.maximize2,
                          size: 14,
                          color: AppColors.textInverse,
                        ),
                      ),
                    ),
                  ),
                if (hasMultiple)
                  Positioned(
                    bottom: 14,
                    left: 0,
                    right: 0,
                    child: IgnorePointer(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          _propertyImages.length,
                          (index) => AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            margin: const EdgeInsets.symmetric(horizontal: 2.5),
                            width: _currentPage == index ? 16 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(3),
                              color: _currentPage == index
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.52),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEditorialHeader(Property p) {
    final priceText =
        p.price > 0 ? AppFormatters.formatNaira(p.price) : 'Price on request';
    final addressText =
        (p.address != null && p.address!.isNotEmpty) ? p.address! : p.location;
    final isActive = p.status.toLowerCase() == 'active';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            _EyebrowPill(
              label: p.status.isNotEmpty ? p.status : 'Pending',
              color: isActive ? AppColors.success : AppColors.danger,
              showDot: true,
            ),
            if (p.isVerified)
              const _EyebrowPill(
                label: 'Verified',
                color: AppColors.primary,
                icon: FeatherIcons.checkCircle,
              ),
            if (p.isFeatured)
              const _EyebrowPill(
                label: 'Featured',
                color: AppColors.warning,
                icon: FeatherIcons.star,
              ),
          ],
        ),
        const SizedBox(height: 12),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            priceText,
            style: AppTextStyles.displayLarge.copyWith(
              fontSize: 28,
              color: AppColors.textPrimary,
              letterSpacing: -0.6,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          p.title,
          style: AppTextStyles.h2.copyWith(
            fontSize: 19,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (addressText.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(
                  FeatherIcons.mapPin,
                  size: 14,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  addressText,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildArchitecturalSpecsBand(Property p) {
    final specs = <({IconData icon, String value, String label})>[
      (
        icon: Icons.king_bed_outlined,
        value: '${p.beds}',
        label: p.beds == 1 ? 'Bed' : 'Beds',
      ),
      (
        icon: Icons.bathtub_outlined,
        value: '${p.baths}',
        label: p.baths == 1 ? 'Bath' : 'Baths',
      ),
      if (p.sqft != null && p.sqft!.isNotEmpty)
        (icon: FeatherIcons.maximize2, value: p.sqft!, label: 'Sq ft'),
      if (p.type.isNotEmpty)
        (icon: FeatherIcons.home, value: p.type, label: 'Type'),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(AppDimens.radius),
        border: Border.all(
          color: AppColors.border,
          width: AppDimens.borderWidth,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          const spacing = 12.0;
          final cols = AppDimens.columnsForWidth(
            constraints.maxWidth,
            minTileWidth: 74,
            minColumns: 2,
            maxColumns: 4,
          );
          final tileWidth =
              (constraints.maxWidth - spacing * (cols - 1)) / cols;

          return Wrap(
            spacing: spacing,
            runSpacing: 12,
            children: specs.map((spec) {
              return SizedBox(
                width: tileWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(spec.icon, size: 14, color: AppColors.primary),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            spec.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w600,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      spec.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.h4.copyWith(
                        fontSize: 15,
                        color: AppColors.textPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }

  Widget _buildPerformanceSection(Property p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Listing Performance',
          style: AppTextStyles.h4.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            const spacing = 10.0;
            final cols = AppDimens.columnsForWidth(
              constraints.maxWidth,
              minTileWidth: 92,
              minColumns: 2,
              maxColumns: 3,
            );
            final tileWidth =
                (constraints.maxWidth - spacing * (cols - 1)) / cols;

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                SizedBox(
                  width: tileWidth,
                  child: _PerformanceStatTile(
                    icon: FeatherIcons.eye,
                    label: 'Views',
                    value: '${p.viewCount}',
                    color: AppColors.primary,
                  ),
                ),
                SizedBox(
                  width: tileWidth,
                  child: _PerformanceStatTile(
                    icon: FeatherIcons.calendar,
                    label: 'Inspections',
                    value: '${p.inspectionBookingCount}',
                    color: AppColors.success,
                  ),
                ),
                SizedBox(
                  width: tileWidth,
                  child: _PerformanceStatTile(
                    icon: FeatherIcons.users,
                    label: 'Leads',
                    value: '${p.leadsCount}',
                    color: AppColors.warning,
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildAboutSection(Property p) {
    final description =
        (p.description != null && p.description!.trim().isNotEmpty)
            ? p.description!.trim()
            : 'No description provided for this property.';
    final canExpand = description.length > 150;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'About this Property',
          style: AppTextStyles.h4.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          description,
          style: AppTextStyles.bodyLarge.copyWith(
            color: AppColors.textSecondary,
            height: 1.6,
          ),
          maxLines: (_isDescriptionExpanded || !canExpand) ? null : 4,
          overflow: (_isDescriptionExpanded || !canExpand)
              ? TextOverflow.visible
              : TextOverflow.ellipsis,
        ),
        if (canExpand) ...[
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => setState(
                () => _isDescriptionExpanded = !_isDescriptionExpanded),
            child: Text(
              _isDescriptionExpanded ? 'Show less' : 'Read more',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildAmenitiesSection(List<String> amenities) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Amenities',
              style: AppTextStyles.h4.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${amenities.length}',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            const spacing = 12.0;
            final cols = AppDimens.columnsForWidth(
              constraints.maxWidth,
              minTileWidth: 135,
              minColumns: 1,
              maxColumns: 3,
            );
            final itemWidth =
                (constraints.maxWidth - spacing * (cols - 1)) / cols;

            return Wrap(
              spacing: spacing,
              runSpacing: 10,
              children: amenities.map((amenity) {
                return SizedBox(
                  width: itemWidth,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: AppColors.primaryLight,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          FeatherIcons.check,
                          size: 11,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          amenity,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.textPrimary,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildLocationSection(Property p) {
    final addressText =
        (p.address != null && p.address!.isNotEmpty) ? p.address! : p.location;
    final lat = p.latitude!;
    final lon = p.longitude!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Location',
          style: AppTextStyles.h4.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: () => _openCoordinatesInMaps(lat, lon),
          borderRadius: BorderRadius.circular(AppDimens.radius),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(AppDimens.radius),
              border: Border.all(
                color: AppColors.border,
                width: AppDimens.borderWidth,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: AppColors.primaryLight,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    FeatherIcons.mapPin,
                    size: 17,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (addressText.isNotEmpty)
                        Text(
                          addressText,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      const SizedBox(height: 2),
                      Text(
                        '${lat.toStringAsFixed(5)}, ${lon.toStringAsFixed(5)} · Open in Maps',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  FeatherIcons.externalLink,
                  size: 15,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _EyebrowPill extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;
  final bool showDot;

  const _EyebrowPill({
    required this.label,
    required this.color,
    this.icon,
    this.showDot = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppDimens.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ] else if (icon != null) ...[
            Icon(icon, size: 11.5, color: color),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _PerformanceStatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _PerformanceStatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(AppDimens.radius),
        border: Border.all(
          color: AppColors.border,
          width: AppDimens.borderWidth,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 14, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.h3.copyWith(
                    fontSize: 17,
                    color: AppColors.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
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
