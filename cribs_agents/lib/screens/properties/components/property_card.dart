import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/core/utils/formatters.dart';
import 'package:cribs_agents/models/property.dart';
import 'package:cribs_agents/screens/properties/edit_property_screen.dart';
import 'package:cribs_agents/screens/properties/view_property_screen.dart';
import 'package:cribs_agents/widgets/app_network_image.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

/// Compact Cribs Arena-style property tile for agent property grids, showing
/// cover image, type pill, direct edit pen icon, tabular price, title, area,
/// and concise specs/views.
class PropertyCard extends StatelessWidget {
  final Property property;
  final VoidCallback? onDelete;
  final bool isViewing;

  const PropertyCard({
    super.key,
    required this.property,
    this.onDelete,
    this.isViewing = false,
  });

  Future<void> _openDetails(BuildContext context) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ViewPropertyScreen(property: property),
      ),
    );
    if (result == true && context.mounted) {
      onDelete?.call();
    }
  }

  Future<void> _openEdit(BuildContext context) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditPropertyScreen(property: property),
      ),
    );
    if (result == true && context.mounted) {
      onDelete?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final images = property.images ?? const [];
    final String? primaryImage = images.isNotEmpty ? images.first : null;
    final String priceLabel = property.price > 0
        ? AppFormatters.formatCompactNaira(property.price)
        : 'Price on request';
    final bool isActive = property.status.toLowerCase() == 'active';

    return CardContainer(
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDimens.radius),
          onTap: () => _openDetails(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              AspectRatio(
                aspectRatio: 1.55,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AppNetworkImage(
                      imagePath: primaryImage,
                      isProperty: true,
                    ),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.62),
                          borderRadius:
                              BorderRadius.circular(AppDimens.radiusPill),
                        ),
                        child: Text(
                          property.type,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textInverse,
                            fontWeight: FontWeight.w700,
                            fontSize: 10,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    if (!isViewing)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Tooltip(
                          message: 'Edit property',
                          child: Material(
                            color: AppColors.surface.withValues(alpha: 0.94),
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () => _openEdit(context),
                              child: Container(
                                width: 30,
                                height: 30,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.border,
                                    width: AppDimens.borderWidth,
                                  ),
                                ),
                                child: const Icon(
                                  FeatherIcons.edit2,
                                  color: AppColors.primary,
                                  size: 14,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            priceLabel,
                            style: AppTextStyles.h3.copyWith(
                              fontSize: 14,
                              color: AppColors.primary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: isActive
                                ? AppColors.success
                                : AppColors.warning,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      property.title,
                      style: AppTextStyles.bodyLarge.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          color: AppColors.textMuted,
                          size: 12,
                        ),
                        const SizedBox(width: 2),
                        Expanded(
                          child: Text(
                            property.location,
                            style: AppTextStyles.bodySmall.copyWith(
                              fontSize: 11,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 2,
                      children: [
                        if (property.beds > 0)
                          _CompactSpec(
                            icon: Icons.king_bed_outlined,
                            text: '${property.beds} bd',
                          ),
                        if (property.baths > 0)
                          _CompactSpec(
                            icon: Icons.bathtub_outlined,
                            text: '${property.baths} ba',
                          ),
                        _CompactSpec(
                          icon: FeatherIcons.eye,
                          text: '${property.viewCount}',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactSpec extends StatelessWidget {
  final IconData icon;
  final String text;

  const _CompactSpec({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: AppColors.textMuted),
        const SizedBox(width: 3),
        Text(
          text,
          style: AppTextStyles.caption.copyWith(
            fontSize: 11,
            color: AppColors.textSecondary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
