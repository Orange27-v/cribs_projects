import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/utils/snackbar_helper.dart';
import 'package:cribs_agents/widgets/app_network_image.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

/// Shared full-screen photo viewer with pinch-to-zoom, page counter,
/// and placeholder/empty-gallery toast protection.
class FullScreenImageViewer extends StatefulWidget {
  final List<String> images;
  final int initialIndex;
  final String? propertyTitle;

  const FullScreenImageViewer({
    super.key,
    required this.images,
    this.initialIndex = 0,
    this.propertyTitle,
  });

  /// Returns true when [path] is empty or points to a placeholder asset.
  static bool isPlaceholder(String? path) {
    if (path == null) return true;
    final lower = path.trim().toLowerCase();
    return lower.isEmpty ||
        lower.contains('property_skeleton') ||
        lower.contains('default_profile') ||
        lower.contains('avatar_placeholder') ||
        lower == 'assets/images/property_skeleton.jpg';
  }

  /// Filters out placeholder paths and opens full screen, or shows a toast
  /// when no real property photo exists.
  static Future<void> openOrToast(
    BuildContext context, {
    required List<String> images,
    int initialIndex = 0,
    String? propertyTitle,
    String emptyMessage = 'No property photos available to view full screen.',
  }) async {
    final validImages = images.where((img) => !isPlaceholder(img)).toList();
    if (validImages.isEmpty) {
      SnackbarHelper.showInfo(context, emptyMessage);
      return;
    }

    final safeIdx = initialIndex.clamp(0, validImages.length - 1);
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => FullScreenImageViewer(
          images: validImages,
          initialIndex: safeIdx,
          propertyTitle: propertyTitle,
        ),
      ),
    );
  }

  @override
  State<FullScreenImageViewer> createState() => _FullScreenImageViewerState();
}

class _FullScreenImageViewerState extends State<FullScreenImageViewer> {
  late final PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    final maxIdx = widget.images.isEmpty ? 0 : widget.images.length - 1;
    _currentIndex = widget.initialIndex.clamp(0, maxIdx);
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.images.length;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFF0B0F19),
        body: SafeArea(
          child: Stack(
            children: [
              if (total == 0)
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        FeatherIcons.image,
                        size: 42,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No property photos available',
                        style: AppTextStyles.bodyLarge.copyWith(
                          color: AppColors.textInverse,
                        ),
                      ),
                    ],
                  ),
                )
              else
                PageView.builder(
                  controller: _pageController,
                  itemCount: total,
                  onPageChanged: (idx) => setState(() => _currentIndex = idx),
                  itemBuilder: (context, index) {
                    return InteractiveViewer(
                      minScale: 1.0,
                      maxScale: 4.0,
                      child: Center(
                        child: AppNetworkImage(
                          imagePath: widget.images[index],
                          isProperty: true,
                          fit: BoxFit.contain,
                          fallbackAsset: 'assets/images/property_skeleton.jpg',
                        ),
                      ),
                    );
                  },
                ),
              Positioned(
                top: 12,
                left: 16,
                right: 16,
                child: Row(
                  children: [
                    if (total > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          borderRadius:
                              BorderRadius.circular(AppDimens.radiusPill),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.16),
                            width: AppDimens.borderWidth,
                          ),
                        ),
                        child: Text(
                          '${_currentIndex + 1} / $total',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textInverse,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    if (widget.propertyTitle != null &&
                        widget.propertyTitle!.isNotEmpty) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.propertyTitle!,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textInverse.withValues(alpha: 0.9),
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ] else
                      const Spacer(),
                    Material(
                      color: Colors.black.withValues(alpha: 0.55),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.16),
                              width: AppDimens.borderWidth,
                            ),
                          ),
                          child: const Icon(
                            FeatherIcons.x,
                            color: AppColors.textInverse,
                            size: 19,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (total > 1)
                Positioned(
                  bottom: 22,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: SmoothPageIndicator(
                      controller: _pageController,
                      count: total,
                      effect: WormEffect(
                        dotHeight: 8,
                        dotWidth: 8,
                        activeDotColor: AppColors.textInverse,
                        dotColor: Colors.white.withValues(alpha: 0.35),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
