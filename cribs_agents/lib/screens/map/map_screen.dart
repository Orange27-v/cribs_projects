import 'dart:async';

import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/map_constants.dart';
import 'package:cribs_agents/screens/map/user_marker_bitmap.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class MapScreen extends StatefulWidget {
  final MapController? controller;
  final List<Map<String, dynamic>> users;
  final String? selectedUserId;
  final Function(Map<String, dynamic> user)? onUserSelected;
  final Function(LatLng)? onMapMoved;
  final LatLng initialCenter;
  final bool myLocationEnabled;
  final bool showCenterPin;

  const MapScreen({
    super.key,
    this.controller,
    this.users = const [],
    this.selectedUserId,
    this.onUserSelected,
    this.onMapMoved,
    required this.initialCenter,
    this.myLocationEnabled = false,
    this.showCenterPin = false,
  });

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class MapController {
  _MapScreenState? _state;

  void _attach(_MapScreenState s) => _state = s;
  void _detach() => _state = null;

  void setUsersVisibility(bool visible) => _state?._setUsersVisibility(visible);
  void updateUserPositions() => _state?._rebuildMarkers();
  Future<void> centerToMyLocation() async =>
      await _state?._centerToMyLocation();
  void centerOnPosition(LatLng pos, double zoom) =>
      _state?._centerOnPosition(pos, zoom);
  void zoomIn() => _state?._zoomIn();
  void zoomOut() => _state?._zoomOut();
  void refreshUsersFully() => _state?._refreshUsersFully();
  void fitToUsers() => _state?._zoomToFitUsers();
}

class _MapScreenState extends State<MapScreen> {
  GoogleMapController? _mapController;
  final UserMarkerBitmapCache _bitmapCache = UserMarkerBitmapCache();

  Set<Marker> _markers = {};
  bool _markersVisible = true;
  bool _hasFitInitialBounds = false;
  int _rebuildGeneration = 0;
  Timer? _avatarRebuildTimer;
  Timer? _notifyDebounceTimer;
  LatLng? _lastNotifiedCenter;
  CameraPosition? _latestCameraPosition;

  @override
  void initState() {
    super.initState();
    widget.controller?._attach(this);
    _rebuildMarkers();
  }

  @override
  void didUpdateWidget(covariant MapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final usersChanged = !_areUserListsEqual(oldWidget.users, widget.users);
    final selectionChanged = oldWidget.selectedUserId != widget.selectedUserId;

    if (usersChanged || selectionChanged) {
      _rebuildMarkers();
    }
    if (usersChanged && widget.users.isNotEmpty && !_hasFitInitialBounds) {
      _hasFitInitialBounds = true;
      _zoomToFitUsers();
    }
  }

  bool _areUserListsEqual(
    List<Map<String, dynamic>> oldList,
    List<Map<String, dynamic>> newList,
  ) {
    if (oldList.length != newList.length) return false;
    final oldIds = oldList.map((u) => u['id']?.toString() ?? '').toSet();
    final newIds = newList.map((u) => u['id']?.toString() ?? '').toSet();
    return oldIds.containsAll(newIds) && newIds.containsAll(oldIds);
  }

  @override
  void dispose() {
    _avatarRebuildTimer?.cancel();
    _notifyDebounceTimer?.cancel();
    _bitmapCache.dispose();
    widget.controller?._detach();
    _mapController?.dispose();
    super.dispose();
  }

  void _scheduleAvatarRebuild() {
    _avatarRebuildTimer?.cancel();
    _avatarRebuildTimer = Timer(const Duration(milliseconds: 250), () {
      if (mounted) _rebuildMarkers();
    });
  }

  Future<void> _rebuildMarkers() async {
    final generation = ++_rebuildGeneration;

    if (!_markersVisible) {
      if (mounted && _markers.isNotEmpty) {
        setState(() => _markers = {});
      }
      return;
    }

    final built = <Marker>{};
    for (final user in widget.users) {
      if (!mounted || generation != _rebuildGeneration) return;

      final point = _parseLatLng(user);
      if (point == null) continue;

      final id = user['id']?.toString() ?? '';
      if (id.isEmpty) continue;

      final isSelected =
          widget.selectedUserId != null && widget.selectedUserId == id;

      final icon = await _bitmapCache.getOrBuild(
        user,
        isSelected: isSelected,
        onAvatarLoaded: _scheduleAvatarRebuild,
      );

      if (!mounted || generation != _rebuildGeneration) return;

      built.add(
        Marker(
          markerId: MarkerId('client_$id'),
          position: point,
          icon: icon,
          zIndexInt: isSelected ? 2 : 1,
          anchor: const Offset(0.5, 0.88),
          onTap: () {
            widget.onUserSelected?.call(user);
            _centerOnPosition(point, MapConstants.focusedZoom);
          },
        ),
      );
    }

    if (mounted && generation == _rebuildGeneration) {
      setState(() => _markers = built);
    }
  }

  LatLng? _parseLatLng(Map<String, dynamic> user) {
    final lat = user['lat'];
    final lon = user['lon'];
    if (lat == null || lon == null) return null;

    final latDouble =
        (lat is num) ? lat.toDouble() : double.tryParse(lat.toString());
    final lonDouble =
        (lon is num) ? lon.toDouble() : double.tryParse(lon.toString());
    if (latDouble == null || lonDouble == null) return null;
    if (latDouble == 0.0 && lonDouble == 0.0) return null;
    return LatLng(latDouble, lonDouble);
  }

  void _refreshUsersFully() {
    if (!mounted) return;
    _rebuildMarkers();
    if (_mapController != null && widget.users.isNotEmpty) {
      _hasFitInitialBounds = true;
      _zoomToFitUsers();
    }
  }

  void _setUsersVisibility(bool visible) {
    if (_markersVisible == visible || !mounted) return;
    _markersVisible = visible;
    _rebuildMarkers();
  }

  Future<void> _centerToMyLocation() async {
    final controller = _mapController;
    if (controller == null) return;

    try {
      if (!await Geolocator.isLocationServiceEnabled()) return;
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );

      if (!mounted) return;
      await controller.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(pos.latitude, pos.longitude),
          MapConstants.defaultZoom,
        ),
      );
    } catch (e) {
      debugPrint('MapScreen GPS center error: $e');
    }
  }

  Future<void> _centerOnPosition(LatLng position, double zoom) async {
    final controller = _mapController;
    if (controller == null) return;
    await controller.animateCamera(CameraUpdate.newLatLngZoom(position, zoom));
  }

  Future<void> _zoomIn() async {
    await _mapController?.animateCamera(CameraUpdate.zoomIn());
  }

  Future<void> _zoomOut() async {
    await _mapController?.animateCamera(CameraUpdate.zoomOut());
  }

  Future<void> _zoomToFitUsers() async {
    final controller = _mapController;
    if (controller == null || widget.users.isEmpty) return;

    final points = widget.users.map(_parseLatLng).whereType<LatLng>().toList();
    if (points.isEmpty) return;

    try {
      if (points.length == 1) {
        await controller.animateCamera(
          CameraUpdate.newLatLngZoom(points.first, MapConstants.focusedZoom),
        );
        return;
      }

      var minLat = points.first.latitude;
      var maxLat = points.first.latitude;
      var minLng = points.first.longitude;
      var maxLng = points.first.longitude;

      for (final point in points) {
        if (point.latitude < minLat) minLat = point.latitude;
        if (point.latitude > maxLat) maxLat = point.latitude;
        if (point.longitude < minLng) minLng = point.longitude;
        if (point.longitude > maxLng) maxLng = point.longitude;
      }

      final spanMeters = Geolocator.distanceBetween(
        minLat,
        minLng,
        maxLat,
        maxLng,
      );

      // Same-street / identical coordinates -> center tightly at focusedZoom.
      if (spanMeters < 180) {
        final center = LatLng((minLat + maxLat) / 2, (minLng + maxLng) / 2);
        await controller.animateCamera(
          CameraUpdate.newLatLngZoom(center, MapConstants.focusedZoom),
        );
        return;
      }

      // Very wide spread (outlier cities) -> center on median cluster so pins stay large and readable.
      if (spanMeters > MapConstants.maxFitClusterSpanMeters) {
        final sortedLats = points.map((p) => p.latitude).toList()..sort();
        final sortedLngs = points.map((p) => p.longitude).toList()..sort();
        final medianCenter = LatLng(
          sortedLats[sortedLats.length ~/ 2],
          sortedLngs[sortedLngs.length ~/ 2],
        );
        await controller.animateCamera(
          CameraUpdate.newLatLngZoom(medianCenter, MapConstants.defaultZoom),
        );
        return;
      }

      await controller.animateCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(
            southwest: LatLng(minLat, minLng),
            northeast: LatLng(maxLat, maxLng),
          ),
          MapConstants.fitBoundsPadding,
        ),
      );
    } catch (e) {
      debugPrint('ZoomToFit error: $e');
    }
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    if (widget.users.isNotEmpty && !_hasFitInitialBounds) {
      _hasFitInitialBounds = true;
      Future.delayed(const Duration(milliseconds: 300), _zoomToFitUsers);
    }
  }

  void _onCameraMove(CameraPosition pos) {
    _latestCameraPosition = pos;
  }

  void _onCameraIdle() {
    _notifyDebounceTimer?.cancel();
    _notifyDebounceTimer = Timer(const Duration(milliseconds: 280), () {
      final camPos = _latestCameraPosition;
      if (camPos == null || !mounted) return;
      final center = camPos.target;
      final last = _lastNotifiedCenter;
      final distance = last == null
          ? double.infinity
          : Geolocator.distanceBetween(
              last.latitude,
              last.longitude,
              center.latitude,
              center.longitude,
            );
      if (distance >= MapConstants.searchAreaThresholdMeters) {
        _lastNotifiedCenter = center;
        widget.onMapMoved?.call(center);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        GoogleMap(
          onMapCreated: _onMapCreated,
          onCameraMove: _onCameraMove,
          onCameraIdle: _onCameraIdle,
          initialCameraPosition: CameraPosition(
            target: widget.initialCenter,
            zoom: MapConstants.defaultZoom,
          ),
          markers: _markers,
          zoomControlsEnabled: false,
          mapToolbarEnabled: false,
          mapType: MapType.normal,
          myLocationEnabled: widget.myLocationEnabled,
          myLocationButtonEnabled: false,
          minMaxZoomPreference: const MinMaxZoomPreference(
            MapConstants.minZoom,
            MapConstants.maxZoom,
          ),
          compassEnabled: false,
          tiltGesturesEnabled: false,
          rotateGesturesEnabled: false,
        ),
        if (widget.showCenterPin)
          const IgnorePointer(
            child: Center(
              child: Icon(
                Icons.location_pin,
                color: AppColors.primary,
                size: 44,
              ),
            ),
          ),
      ],
    );
  }
}
