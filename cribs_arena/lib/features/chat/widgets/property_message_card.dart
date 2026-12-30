import 'package:flutter/material.dart';
import 'package:feather_icons/feather_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimens.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../widgets/app_network_image.dart';
import '../../../widgets/status_badge.dart';
import '../models/chat_models.dart';

/// Clean hairline-bordered property inquiry card for chat messages.
class PropertyMessageCard extends StatefulWidget {
  final ChatMessage message;
  final bool isUser;
  final VoidCallback? onBookInspection;
  final VoidCallback? onViewProperty;

  const PropertyMessageCard({
    super.key,
    required this.message,
    required this.isUser,
    this.onBookInspection,
    this.onViewProperty,
  });

  @override
  State<PropertyMessageCard> createState() => _PropertyMessageCardState();
}

class _PropertyMessageCardState extends State<PropertyMessageCard> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final property = widget.message.propertyData!;
    final images = property.images
        .map((img) => AppFormatters.resolveStorageUrl(img, isProperty: true))
        .where(
          (u) =>
              u.isNotEmpty &&
              (u.startsWith('http://') || u.startsWith('https://')) &&
              !u.contains('property_skeleton'),
        )
        .toList();

    return Column(
      crossAxisAlignment:
          widget.isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.76,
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
              // Image carousel
              AspectRatio(
                aspectRatio: 16 / 10,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (images.isNotEmpty)
                      PageView.builder(
                        controller: _pageController,
                        onPageChanged: (i) =>
                            setState(() => _currentIndex = i),
                        itemCount: images.length,
                        itemBuilder: (_, index) {
                          return AppNetworkImage(
                            imagePath: images[index],
                            isProperty: true,
                            fit: BoxFit.cover,
                          );
                        },
                      )
                    else
                      _imagePlaceholder(),
                    if (property.listingType.isNotEmpty)
                      Positioned(
                        top: 10,
                        left: 10,
                        child: StatusBadge(
                          text: property.listingType,
                          color: AppColors.textInverse,
                          backgroundColor: AppColors.primary,
                        ),
                      ),
                    if (images.length > 1)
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
                            '${_currentIndex + 1}/${images.length}',
                            style: const TextStyle(
                              color: Colors.white,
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
                    if (property.price > 0) ...[
                      Text(
                        AppFormatters.formatNaira(property.price),
                        style: AppTextStyles.h3.copyWith(
                          color: AppColors.primary,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 3),
                    ],
                    Text(
                      property.title.isNotEmpty
                          ? property.title
                          : '${property.beds} Bed ${property.type}',
                      style: AppTextStyles.bodyLarge.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (property.location.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        property.location,
                        style: AppTextStyles.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    if (property.beds > 0 || property.baths > 0) ...[
                      const SizedBox(height: 6),
                      Text(
                        '${property.beds} Beds • ${property.baths} Baths',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Divider(height: 1),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: widget.onViewProperty,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(FeatherIcons.eye,
                                size: 15, color: AppColors.primary),
                            const SizedBox(width: 5),
                            Text(
                              'View',
                              style: AppTextStyles.button.copyWith(
                                fontSize: 13,
                                color: AppColors.primary,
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
                      onTap: widget.onBookInspection,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(FeatherIcons.calendar,
                                size: 15, color: AppColors.primary),
                            const SizedBox(width: 5),
                            Text(
                              'Schedule',
                              style: AppTextStyles.button.copyWith(
                                fontSize: 13,
                                color: AppColors.primary,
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
        const SizedBox(height: 3),
        Text(
          widget.message.time,
          style: AppTextStyles.caption.copyWith(
            fontSize: 10,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      color: AppColors.surfaceSubtle,
      child: const Center(
        child: Icon(
          FeatherIcons.home,
          size: 32,
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}
