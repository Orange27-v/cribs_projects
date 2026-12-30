import 'package:flutter/material.dart';

/// Design tokens and responsive sizing helpers modeled after Sendalli's flat UI.
class AppDimens {
  AppDimens._();

  // Corner radii
  static const double radiusSmall = 6.0;
  static const double radius = 12.0;
  static const double radiusLarge = 16.0;
  static const double radiusButton = 28.0;
  static const double radiusPill = 28.0;

  // Border widths
  static const double borderWidth = 0.5;
  static const double borderWidthMedium = 1.0;
  static const double borderWidthThick = 1.5;

  // Base screen padding
  static const double screenPaddingH = 16.0;
  static const double screenPaddingV = 12.0;

  // Card / container inner padding
  static const double cardPadding = 14.0;
  static const double cardPaddingLarge = 18.0;

  static const EdgeInsets screenInsets = EdgeInsets.symmetric(
    horizontal: screenPaddingH,
    vertical: screenPaddingV,
  );

  static const EdgeInsets screenInsetsH = EdgeInsets.symmetric(
    horizontal: screenPaddingH,
  );

  /// Responsive horizontal padding for phones, compact screens, and tablets.
  static double horizontalPadding(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= 900) return 32.0;
    if (width >= 600) return 24.0;
    if (width < 360) return 12.0;
    return screenPaddingH;
  }

  static EdgeInsets adaptiveScreenInsets(BuildContext context) =>
      EdgeInsets.symmetric(
        horizontal: horizontalPadding(context),
        vertical: screenPaddingV,
      );

  static EdgeInsets adaptiveScreenInsetsH(BuildContext context) =>
      EdgeInsets.symmetric(horizontal: horizontalPadding(context));

  /// Computes adaptive grid column count for an explicit available width.
  static int columnsForWidth(
    double availableWidth, {
    double minTileWidth = 170.0,
    int minColumns = 2,
    int maxColumns = 4,
  }) {
    final raw = (availableWidth / minTileWidth).floor();
    return raw.clamp(minColumns, maxColumns);
  }

  /// Computes adaptive grid column count based on available screen width.
  static int gridCrossAxisCount(
    BuildContext context, {
    double minTileWidth = 170.0,
    int minColumns = 2,
    int maxColumns = 4,
  }) {
    final available =
        MediaQuery.sizeOf(context).width - (horizontalPadding(context) * 2);
    return columnsForWidth(
      available,
      minTileWidth: minTileWidth,
      minColumns: minColumns,
      maxColumns: maxColumns,
    );
  }

  /// Computes an aspect ratio adjusted for text scaling and column count.
  static double gridChildAspectRatioForCols(
    BuildContext context, {
    required int cols,
    double baseRatio = 0.74,
  }) {
    final scale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.35);
    final widthAdjustment = cols > 2 ? 0.04 : 0.0;
    return ((baseRatio + widthAdjustment) / (1 + (scale - 1) * 0.45))
        .clamp(0.56, 1.0);
  }

  static double gridChildAspectRatio(
    BuildContext context, {
    double minTileWidth = 170.0,
    double baseRatio = 0.74,
  }) {
    final cols = gridCrossAxisCount(context, minTileWidth: minTileWidth);
    return gridChildAspectRatioForCols(
      context,
      cols: cols,
      baseRatio: baseRatio,
    );
  }

  /// Responsive grid delegate driven by actual [LayoutBuilder] constraints.
  static SliverGridDelegateWithFixedCrossAxisCount responsiveGridForWidth(
    BuildContext context,
    double availableWidth, {
    double minTileWidth = 170.0,
    double baseAspectRatio = 0.74,
    double spacing = 12.0,
  }) {
    final cols = columnsForWidth(availableWidth, minTileWidth: minTileWidth);
    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: cols,
      crossAxisSpacing: spacing,
      mainAxisSpacing: spacing,
      childAspectRatio: gridChildAspectRatioForCols(
        context,
        cols: cols,
        baseRatio: baseAspectRatio,
      ),
    );
  }

  /// Shared responsive card GridView delegate using viewport width fallback.
  static SliverGridDelegateWithFixedCrossAxisCount responsiveCardGrid(
    BuildContext context, {
    double minTileWidth = 170.0,
    double baseAspectRatio = 0.74,
    double spacing = 12.0,
  }) {
    final available =
        MediaQuery.sizeOf(context).width - (horizontalPadding(context) * 2);
    return responsiveGridForWidth(
      context,
      available,
      minTileWidth: minTileWidth,
      baseAspectRatio: baseAspectRatio,
      spacing: spacing,
    );
  }

  /// Responsive width for horizontal carousels (adapts to viewport width).
  static double carouselItemWidth(
    BuildContext context, {
    double fraction = 0.78,
    double minWidth = 148.0,
    double maxWidth = 360.0,
  }) {
    final width = MediaQuery.sizeOf(context).width;
    return (width * fraction).clamp(minWidth, maxWidth);
  }

  /// Responsive height for image sliders, banners, and media headers.
  static double mediaHeight(
    BuildContext context, {
    double fraction = 0.24,
    double minHeight = 140.0,
    double maxHeight = 320.0,
  }) {
    final height = MediaQuery.sizeOf(context).height;
    return (height * fraction).clamp(minHeight, maxHeight);
  }
}
