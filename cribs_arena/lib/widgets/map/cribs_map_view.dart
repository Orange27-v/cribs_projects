import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimens.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/constants/map_constants.dart';
import '../../models/agent.dart';
import 'agent_marker_bitmap.dart';

/// Unified, 60fps Google Maps view modeled after SendalliMapView.
///
/// Uses native [GoogleMap] markers with cached custom avatar bitmaps, clean
/// hairline controls, and an explicit "Search this area" trigger when panned.
class CribsMapView extends StatefulWidget {
  final LatLng initialCenter;
  final List<Agent> agents;
  final Agent? selectedAgent;
  final bool isLoading;
  final bool isFullScreen;
  final ValueChanged<Agent> onAgentSelected;
  final ValueChanged<LatLng> onSearchArea;
  final ValueChanged<LatLng>? onCameraTargetChanged;
  final VoidCallback? onToggleFullScreen;
  final VoidCallback? onMyLocationPressed;

  const CribsMapView({
    super.key,
    required this.initialCenter,
    required this.agents,
    required this.onAgentSelected,
    required this.onSearchArea,
    this.selectedAgent,
    this.isLoading = false,
    this.isFullScreen = false,
    this.onCameraTargetChanged,
    this.onToggleFullScreen,
    this.onMyLocationPressed,
  });

  @override
  State<CribsMapView> createState() => CribsMapViewState();
}

class CribsMapViewState extends State<CribsMapView> {
  GoogleMapController? _mapController;
  final AgentMarkerBitmapCache _bitmapCache = AgentMarkerBitmapCache();

  Set<Marker> _markers = {};
  LatLng? _lastFetchedCenter;
  LatLng? _latestCenter;
  bool _showSearchThisArea = false;
  bool _hasFitInitialBounds = false;

  @override
  void initState() {
    super.initState();
    _lastFetchedCenter = widget.initialCenter;
    _latestCenter = widget.initialCenter;
    _rebuildMarkers();
  }

  @override
  void didUpdateWidget(covariant CribsMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final agentsChanged = !_sameAgents(oldWidget.agents, widget.agents);
    final selectionChanged =
        oldWidget.selectedAgent?.id != widget.selectedAgent?.id;

    if (agentsChanged || selectionChanged) {
      _rebuildMarkers();
    }
    if (agentsChanged && widget.agents.isNotEmpty && !_hasFitInitialBounds) {
      _hasFitInitialBounds = true;
      fitToAgents();
    }
  }

  bool _sameAgents(List<Agent> a, List<Agent> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id) return false;
    }
    return true;
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _rebuildMarkers() async {
    final Set<Marker> built = {};
    for (final agent in widget.agents) {
      if (agent.latitude == null || agent.longitude == null) continue;
      final isSelected = widget.selectedAgent?.id == agent.id;
      final icon = await _bitmapCache.getOrBuild(
        agent,
        isSelected: isSelected,
        onAvatarLoaded: () {
          if (mounted) _rebuildMarkers();
        },
      );
      built.add(
        Marker(
          markerId: MarkerId('agent_${agent.id}'),
          position: LatLng(agent.latitude!, agent.longitude!),
          icon: icon,
          zIndexInt: isSelected ? 2 : 1,
          anchor: const Offset(0.5, 0.85),
          onTap: () {
            widget.onAgentSelected(agent);
            animateTo(
              LatLng(agent.latitude!, agent.longitude!),
              zoom: MapConstants.focusedZoom,
            );
          },
        ),
      );
    }

    if (mounted) {
      setState(() => _markers = built);
    }
  }

  Future<void> animateTo(LatLng target, {double? zoom}) async {
    final controller = _mapController;
    if (controller == null) return;
    if (zoom != null) {
      await controller.animateCamera(CameraUpdate.newLatLngZoom(target, zoom));
    } else {
      await controller.animateCamera(CameraUpdate.newLatLng(target));
    }
  }

  Future<void> fitToAgents() async {
    final controller = _mapController;
    if (controller == null) return;
    final pts = widget.agents
        .where((a) => a.latitude != null && a.longitude != null)
        .map((a) => LatLng(a.latitude!, a.longitude!))
        .toList();
    if (pts.isEmpty) return;

    if (pts.length == 1) {
      await animateTo(pts.first, zoom: MapConstants.focusedZoom);
      return;
    }

    double minLat = pts.first.latitude;
    double maxLat = pts.first.latitude;
    double minLng = pts.first.longitude;
    double maxLng = pts.first.longitude;

    for (final p in pts) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }

    try {
      await controller.animateCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(
            southwest: LatLng(minLat, minLng),
            northeast: LatLng(maxLat, maxLng),
          ),
          72,
        ),
      );
    } catch (_) {
      // Bounds animation can throw if map layout has zero size during transition.
    }
  }

  void markSearchedAt(LatLng center) {
    _lastFetchedCenter = center;
    if (_showSearchThisArea && mounted) {
      setState(() => _showSearchThisArea = false);
    }
  }

  void _onCameraMove(CameraPosition pos) {
    _latestCenter = pos.target;
    widget.onCameraTargetChanged?.call(pos.target);
  }

  void _onCameraIdle() {
    final current = _latestCenter;
    final last = _lastFetchedCenter;
    if (current == null || last == null) return;

    final movedMeters = Geolocator.distanceBetween(
      last.latitude,
      last.longitude,
      current.latitude,
      current.longitude,
    );
    final shouldShow = movedMeters >= MapConstants.searchAreaThresholdMeters;
    if (shouldShow != _showSearchThisArea && mounted) {
      setState(() => _showSearchThisArea = shouldShow);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        GoogleMap(
          onMapCreated: (controller) {
            _mapController = controller;
            if (widget.agents.isNotEmpty && !_hasFitInitialBounds) {
              _hasFitInitialBounds = true;
              Future.delayed(const Duration(milliseconds: 300), fitToAgents);
            }
          },
          onCameraMove: _onCameraMove,
          onCameraIdle: _onCameraIdle,
          initialCameraPosition: CameraPosition(
            target: widget.initialCenter,
            zoom: MapConstants.defaultZoom,
          ),
          markers: _markers,
          zoomControlsEnabled: false,
          mapToolbarEnabled: false,
          myLocationEnabled: true,
          myLocationButtonEnabled: false,
          compassEnabled: false,
          tiltGesturesEnabled: false,
          rotateGesturesEnabled: false,
          minMaxZoomPreference: const MinMaxZoomPreference(
            MapConstants.minZoom,
            MapConstants.maxZoom,
          ),
        ),

        // Subtle loading bar at the top while fetching agents
        if (widget.isLoading)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(
              minHeight: 2.5,
              color: AppColors.primary,
              backgroundColor: AppColors.primaryLight,
            ),
          ),

        // Top-left nearby agent count badge
        Positioned(
          top: 12,
          left: 14,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppDimens.radiusPill),
              border: Border.all(
                color: AppColors.border,
                width: AppDimens.borderWidth,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: widget.agents.isNotEmpty
                        ? AppColors.success
                        : AppColors.textMuted,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  '${widget.agents.length} ${widget.agents.length == 1 ? 'agent' : 'agents'} nearby',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),

        // Floating "Search this area" chip when panned >500m
        if (_showSearchThisArea && !widget.isLoading)
          Positioned(
            top: 12,
            right: 14,
            child: Material(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(AppDimens.radiusPill),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                onTap: () {
                  final target = _latestCenter ?? widget.initialCenter;
                  markSearchedAt(target);
                  widget.onSearchArea(target);
                },
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.refresh_rounded,
                        size: 15,
                        color: AppColors.textInverse,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Search this area',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textInverse,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

        // Right-side map controls modeled on SendalliMapView
        Positioned(
          bottom: widget.selectedAgent != null ? 150 : 20,
          right: 14,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.onToggleFullScreen != null) ...[
                _MapControlButton(
                  icon: widget.isFullScreen
                      ? Icons.fullscreen_exit_rounded
                      : Icons.fullscreen_rounded,
                  tooltip:
                      widget.isFullScreen ? 'Exit Fullscreen' : 'Fullscreen',
                  onTap: widget.onToggleFullScreen!,
                ),
                const SizedBox(height: 8),
              ],
              _MapControlButton(
                icon: Icons.my_location_rounded,
                tooltip: 'My Location',
                onTap: () {
                  if (widget.onMyLocationPressed != null) {
                    widget.onMyLocationPressed!();
                  } else {
                    animateTo(widget.initialCenter,
                        zoom: MapConstants.defaultZoom);
                  }
                },
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppDimens.radius),
                  border: Border.all(
                    color: AppColors.border,
                    width: AppDimens.borderWidth,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(AppDimens.radius),
                      ),
                      onTap: () =>
                          _mapController?.animateCamera(CameraUpdate.zoomIn()),
                      child: const Padding(
                        padding: EdgeInsets.all(9),
                        child: Icon(Icons.add_rounded,
                            size: 20, color: AppColors.textPrimary),
                      ),
                    ),
                    const Divider(height: 1, thickness: 0.5),
                    InkWell(
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(AppDimens.radius),
                      ),
                      onTap: () =>
                          _mapController?.animateCamera(CameraUpdate.zoomOut()),
                      child: const Padding(
                        padding: EdgeInsets.all(9),
                        child: Icon(Icons.remove_rounded,
                            size: 20, color: AppColors.textPrimary),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MapControlButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _MapControlButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimens.radius),
          side: const BorderSide(
            color: AppColors.border,
            width: AppDimens.borderWidth,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDimens.radius),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(9),
            child: Icon(icon, size: 20, color: AppColors.primary),
          ),
        ),
      ),
    );
  }
}
