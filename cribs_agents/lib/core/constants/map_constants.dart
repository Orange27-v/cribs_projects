import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Shared map constants and thresholds for Cribs Agents discovery maps.
class MapConstants {
  MapConstants._();

  static const LatLng defaultCenter = LatLng(6.4474, 3.4723);

  // Higher street-level default & focused zoom so nearby markers stay well-spaced and easy to spot.
  static const double defaultZoom = 15.2;
  static const double focusedZoom = 16.8;
  static const double fitBoundsPadding = 64.0;
  static const double maxFitClusterSpanMeters = 25000.0;
  static const double minZoom = 5.0;
  static const double maxZoom = 20.0;

  static const double searchAreaThresholdMeters = 500.0;
  static const double nearbyRadiusKm = 15.0;
}
