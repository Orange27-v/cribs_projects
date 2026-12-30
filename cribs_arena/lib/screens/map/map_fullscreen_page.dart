import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/constants/map_constants.dart';
import '../../models/agent.dart';
import '../../services/api_service.dart';
import '../../utils/error_handler.dart';
import '../../utils/snackbar_helper.dart';
import '../../widgets/app_header_bar.dart';
import '../../widgets/map/cribs_map_view.dart';
import '../../widgets/map/map_agent_preview_card.dart';
import '../agents/agent_profile_bottom_sheet.dart';

/// Distraction-free full-screen discovery map sharing [CribsMapView].
class MapFullscreenPage extends StatefulWidget {
  final LatLng initialCenter;
  final List<Agent> initialAgents;

  const MapFullscreenPage({
    super.key,
    required this.initialCenter,
    required this.initialAgents,
  });

  @override
  State<MapFullscreenPage> createState() => _MapFullscreenPageState();
}

class _MapFullscreenPageState extends State<MapFullscreenPage> {
  final ApiService _apiService = ApiService();
  final GlobalKey<CribsMapViewState> _mapKey = GlobalKey<CribsMapViewState>();

  late List<Agent> _agents;
  Agent? _selectedAgent;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _agents = List<Agent>.from(widget.initialAgents);
  }

  Future<void> _fetchAgents(LatLng center) async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _selectedAgent = null;
    });

    try {
      final found = await _apiService
          .getAgents(center.latitude, center.longitude)
          .timeout(const Duration(seconds: 20));
      if (!mounted) return;
      setState(() {
        _agents = found;
        _isLoading = false;
      });
      _mapKey.currentState?.markSearchedAt(center);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      SnackbarHelper.showError(context, ErrorHandler.getErrorMessage(e));
    }
  }

  Future<void> _centerOnUserLocation() async {
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      final target = LatLng(pos.latitude, pos.longitude);
      await _mapKey.currentState
          ?.animateTo(target, zoom: MapConstants.defaultZoom);
      await _fetchAgents(target);
    } catch (_) {
      if (mounted) {
        SnackbarHelper.showError(context, 'Unable to get current location');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppHeaderBar(
        title: 'Explore Agents Map',
        subtitle: 'Pan map and tap Search this area',
      ),
      body: Stack(
        children: [
          CribsMapView(
            key: _mapKey,
            initialCenter: widget.initialCenter,
            agents: _agents,
            selectedAgent: _selectedAgent,
            isLoading: _isLoading,
            isFullScreen: true,
            onAgentSelected: (agent) => setState(() => _selectedAgent = agent),
            onSearchArea: _fetchAgents,
            onMyLocationPressed: _centerOnUserLocation,
            onToggleFullScreen: () => Navigator.of(context).pop(),
          ),
          if (_selectedAgent != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: MapAgentPreviewCard(
                  agent: _selectedAgent!,
                  onClose: () => setState(() => _selectedAgent = null),
                  onViewProfile: () {
                    final agent = _selectedAgent!;
                    setState(() => _selectedAgent = null);
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => AgentProfileBottomSheet(agent: agent),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}
