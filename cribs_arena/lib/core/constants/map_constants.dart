import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Shared map constants and thresholds for Cribs Arena discovery maps.
class MapConstants {
  MapConstants._();

  /// Fallback center (Victoria Island / Lekki, Lagos) when GPS is unavailable.
  static const LatLng defaultCenter = LatLng(6.4474, 3.4723);

  static const double defaultZoom = 13.5;
  static const double focusedZoom = 15.5;
  static const double minZoom = 5.0;
  static const double maxZoom = 20.0;

  /// Minimum camera pan distance in meters before offering "Search this area".
  static const double searchAreaThresholdMeters = 500.0;

  /// Default radius in kilometers sent to `/agents/nearby`.
  static const double nearbyRadiusKm = 10.0;
}
