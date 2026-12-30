import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/core/utils/formatters.dart';
import 'package:cribs_agents/widgets/app_network_image.dart';
import 'package:cribs_agents/widgets/full_screen_image_viewer.dart';
import 'package:cribs_agents/widgets/status_badge.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

/// Hairline-bordered property message card matching Cribs Arena's chat card layout.
class AgentPropertyMessageCard extends StatefulWidget {
  final String title;
  final String type;
  final String location;
  final double price;
  final int beds;
  final int baths;
  final List<String> images;
  final String listingType;
  final String time;
  final bool isMe;
  final VoidCallback? onViewProperty;
  final VoidCallback? onViewBookings;

  const AgentPropertyMessageCard({
    super.key,
    required this.title,
    required this.type,
    required this.location,
    required this.price,
    required this.beds,
    required this.baths,
    required this.images,
    required this.listingType,
    required this.time,
    required this.isMe,
    this.onViewProperty,
    this.onViewBookings,
  });

  @override
  State<AgentPropertyMessageCard> createState() =>
      _AgentPropertyMessageCardState();
}

class _AgentPropertyMessageCardState extends State<AgentPropertyMessageCard> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final validImages = widget.images
        .map((img) => AppFormatters.resolveStorageUrl(img, isProperty: true))
        .where(
          (u) =>
              u.isNotEmpty &&
              (u.startsWith('http://') || u.startsWith('https://')) &&
              !u.contains('property_skeleton'),
        )
        .toList();

    final displayTitle = widget.title.isNotEmpty
        ? widget.title
        : '${widget.beds} Bed ${widget.type}';

    return Column(
      crossAxisAlignment:
          widget.isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.76,
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
            border: Border.all(
              color: AppColors.border,
              width: AppDimens.borderWidth,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 16 / 10,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (validImages.isNotEmpty)
                      PageView.builder(
                        controller: _pageController,
                        onPageChanged: (index) =>
                            setState(() => _currentIndex = index),
                        itemCount: validImages.length,
                        itemBuilder: (_, index) {
                          return GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => FullScreenImageViewer.openOrToast(
                              context,
                              images: validImages,
                              initialIndex: index,
                              propertyTitle: displayTitle,
                            ),
                            child: AppNetworkImage(
                              imagePath: validImages[index],
                              isProperty: true,
                              fit: BoxFit.cover,
                            ),
                          );
                        },
                      )
                    else
                      Container(
                        color: AppColors.surfaceSubtle,
                        child: const Center(
                          child: Icon(
                            FeatherIcons.home,
                            size: 36,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    if (widget.listingType.isNotEmpty)
                      Positioned(
                        top: 10,
                        left: 10,
                        child: StatusBadge(
                          text: widget.listingType,
                          color: AppColors.textInverse,
                          backgroundColor: AppColors.primary,
                        ),
                      ),
                    if (validImages.length > 1)
                      Positioned(
                        bottom: 8,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${_currentIndex + 1}/${validImages.length}',
                            style: const TextStyle(
                              color: AppColors.textInverse,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.price > 0) ...[
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          AppFormatters.formatNaira(widget.price),
                          style: AppTextStyles.h3.copyWith(
                            color: AppColors.primary,
                            fontSize: 16,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                    ],
                    Text(
                      displayTitle,
                      style: AppTextStyles.bodyLarge.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (widget.location.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(
                            FeatherIcons.mapPin,
                            size: 12,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              widget.location,
                              style: AppTextStyles.bodySmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (widget.beds > 0 || widget.baths > 0) ...[
                      const SizedBox(height: 6),
                      Text(
                        '${widget.beds} Beds • ${widget.baths} Baths',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Divider(height: 0.5, thickness: 0.5),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: widget.onViewProperty,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 11,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              FeatherIcons.eye,
                              size: 14,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                'View',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.button.copyWith(
                                  fontSize: 12.5,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Container(width: 0.5, height: 38, color: AppColors.border),
                  Expanded(
                    child: InkWell(
                      onTap: widget.onViewBookings,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 11,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              FeatherIcons.calendar,
                              size: 14,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                'Schedule',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.button.copyWith(
                                  fontSize: 12.5,
                                  color: AppColors.primary,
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
            ],
          ),
        ),
        if (widget.time.isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(
            widget.time,
            style: AppTextStyles.caption.copyWith(
              fontSize: 10,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ],
    );
  }
}
