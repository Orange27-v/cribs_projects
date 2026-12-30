import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../core/utils/formatters.dart';

/// Unified network image loader using [AppFormatters.resolveStorageUrl]
/// with clean asset fallbacks and zero double-slash URL bugs.
class AppNetworkImage extends StatelessWidget {
  final String? imagePath;
  final String fallbackAsset;
  final BoxFit fit;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final bool isProperty;

  const AppNetworkImage({
    super.key,
    required this.imagePath,
    this.fallbackAsset = 'assets/images/property_skeleton.jpg',
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.borderRadius,
    this.isProperty = false,
  });

  const AppNetworkImage.avatar({
    super.key,
    required this.imagePath,
    this.width,
    this.height,
    this.borderRadius,
  })  : fallbackAsset = 'assets/images/default_profile.jpg',
        fit = BoxFit.cover,
        isProperty = false;

  @override
  Widget build(BuildContext context) {
    final resolved =
        AppFormatters.resolveStorageUrl(imagePath, isProperty: isProperty);
    final Widget image;

    if (resolved.startsWith('http://') || resolved.startsWith('https://')) {
      image = Image.network(
        resolved,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => Image.asset(
          fallbackAsset,
          width: width,
          height: height,
          fit: fit,
        ),
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            width: width,
            height: height,
            color: AppColors.surfaceSubtle,
          );
        },
      );
    } else if (resolved.startsWith('assets/')) {
      image = Image.asset(
        resolved,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => Image.asset(
          fallbackAsset,
          width: width,
          height: height,
          fit: fit,
        ),
      );
    } else {
      image = Image.asset(
        fallbackAsset,
        width: width,
        height: height,
        fit: fit,
      );
    }

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: image,
      );
    }
    return image;
  }
}
