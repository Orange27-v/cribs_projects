import 'package:flutter/material.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/core/utils/formatters.dart';
import 'package:cribs_arena/models/listed_property.dart';
import 'package:cribs_arena/widgets/app_network_image.dart';

/// Clean horizontal listing card styled with hairline borders and compact metadata.
class PropertyListItem extends StatefulWidget {
  final ListedProperty property;
  final VoidCallback? onBookmarkTap;

  const PropertyListItem({
    super.key,
    required this.property,
    this.onBookmarkTap,
  });

  @override
  State<PropertyListItem> createState() => _PropertyListItemState();
}

class _PropertyListItemState extends State<PropertyListItem> {
  final PageController _pageController = PageController();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.property;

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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: AppDimens.carouselItemWidth(
              context,
              fraction: 0.28,
              minWidth: 96,
              maxWidth: 144,
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (p.images.isNotEmpty)
                  PageView.builder(
                    controller: _pageController,
                    itemCount: p.images.length,
                    itemBuilder: (_, index) =>
                        AppNetworkImage(imagePath: p.images[index]),
                  )
                else
                  const AppNetworkImage(imagePath: null),
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.62),
                      borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                    ),
                    child: Text(
                      p.type,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textInverse,
                        fontWeight: FontWeight.w700,
                        fontSize: 9.5,
                      ),
                    ),
                  ),
                ),
                if (p.images.length > 1)
                  Positioned(
                    bottom: 6,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: SmoothPageIndicator(
                        controller: _pageController,
                        count: p.images.length,
                        effect: const WormEffect(
                          dotHeight: 5,
                          dotWidth: 5,
                          activeDotColor: AppColors.textInverse,
                          dotColor: Colors.white54,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          p.title,
                          style: AppTextStyles.h3.copyWith(fontSize: 13.5),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 4),
                      InkWell(
                        onTap: widget.onBookmarkTap,
                        borderRadius: BorderRadius.circular(14),
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: Icon(
                            p.isBookmarked
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            color: p.isBookmarked
                                ? AppColors.primary
                                : AppColors.textMuted,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 13,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          p.location,
                          style: AppTextStyles.bodySmall.copyWith(fontSize: 11.5),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          if (p.beds > 0)
                            _CompactStat(
                              icon: Icons.king_bed_outlined,
                              text: '${p.beds}',
                            ),
                          if (p.beds > 0 && p.baths > 0)
                            const SizedBox(width: 10),
                          if (p.baths > 0)
                            _CompactStat(
                              icon: Icons.bathtub_outlined,
                              text: '${p.baths}',
                            ),
                        ],
                      ),
                      if (p.price != null && p.price! > 0)
                        Text(
                          AppFormatters.formatCompactNaira(p.price!),
                          style: AppTextStyles.h3.copyWith(
                            fontSize: 14,
                            color: AppColors.primary,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactStat extends StatelessWidget {
  final IconData icon;
  final String text;

  const _CompactStat({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AppColors.textMuted),
        const SizedBox(width: 3),
        Text(
          text,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.textSecondary,
            fontSize: 11.5,
          ),
        ),
      ],
    );
  }
}
