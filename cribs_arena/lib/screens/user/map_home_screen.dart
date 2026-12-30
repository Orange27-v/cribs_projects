import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimens.dart';
import '../../core/constants/map_constants.dart';
import '../../core/navigation/app_navigator.dart';
import '../../helpers/chat_helper.dart';
import '../../models/agent.dart';
import '../../provider/user_provider.dart';
import '../../services/api_service.dart';
import '../../services/chat_service.dart';
import '../../services/socket_service.dart';
import '../../utils/error_handler.dart';
import '../../utils/snackbar_helper.dart';
import '../../widgets/map/cribs_map_view.dart';
import '../../widgets/map/map_agent_preview_card.dart';
import '../../widgets/state_views.dart';
import '../agents/agent_profile_bottom_sheet.dart';
import '../chat/conversation.dart';
import '../map/map_fullscreen_page.dart';
import '../map/quick_search_tags_widget.dart';
import '../search/searchbar.dart';

class MapHomeScreen extends StatefulWidget {
  const MapHomeScreen({super.key});

  @override
  State<MapHomeScreen> createState() => _MapHomeScreenState();
}

class _MapHomeScreenState extends State<MapHomeScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  final ApiService _apiService = ApiService();
  final ChatService _chatService = ChatService();
  final GlobalKey<CribsMapViewState> _mapKey = GlobalKey<CribsMapViewState>();

  LatLng? _initialCenter;
  LatLng? _currentCenter;
  List<Agent> _agents = [];
  Agent? _selectedAgent;
  bool _isLoading = true;
  bool _isOpeningChat = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initLocationAndLoad());
  }

  Future<void> _initLocationAndLoad() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    LatLng target = MapConstants.defaultCenter;
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (enabled) {
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission != LocationPermission.denied &&
            permission != LocationPermission.deniedForever) {
          final pos = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: Duration(seconds: 10),
            ),
          );
          target = LatLng(pos.latitude, pos.longitude);
        }
      }
    } catch (e) {
      debugPrint('MapHomeScreen location fallback: $e');
    }

    if (!mounted) return;
    setState(() {
      _initialCenter = target;
      _currentCenter = target;
    });
    await _fetchAgents(target);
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
        _currentCenter = center;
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
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(context, 'Unable to get current location');
      }
    }
  }

  void _showAgentProfile(Agent agent) {
    setState(() => _selectedAgent = null);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AgentProfileBottomSheet(agent: agent),
    );
  }

  Future<void> _openChatWithAgent(Agent agent) async {
    if (_isOpeningChat) return;
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    if (userProvider.user == null) {
      SnackbarHelper.showError(context, 'Please log in to start a chat');
      return;
    }

    setState(() => _isOpeningChat = true);
    try {
      final chatData = ChatHelper.constructChatData(
        user: userProvider.user!,
        agent: {
          'agent_id': agent.agentId,
          'first_name': agent.firstName,
          'last_name': agent.lastName,
          'profile_image': agent.profileImage,
        },
      );

      final conversationId = await _chatService.findOrCreateConversation(
        userId: chatData['userId'],
        agentId: chatData['agentId'],
        userName: chatData['userName'],
        userAvatar: chatData['userAvatar'],
        agentName: chatData['agentName'],
        agentAvatar: chatData['agentAvatar'],
        tags: List<String>.from(chatData['tags'] ?? []),
      );

      if (!SocketService.isConnected()) {
        SocketService.connect(chatData['userId']);
      }

      if (!mounted) return;
      await AppNavigator.push(
        context,
        ConversationScreen(
          conversationId: conversationId,
          otherParticipantId: chatData['agentId'],
          agentName: chatData['agentName'],
          agentImageUrl: chatData['agentAvatar'],
        ),
      );
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(context, ErrorHandler.getErrorMessage(e));
      }
    } finally {
      if (mounted) setState(() => _isOpeningChat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Container(
      color: AppColors.background,
      child: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(
              AppDimens.screenPaddingH,
              10,
              AppDimens.screenPaddingH,
              10,
            ),
            child: Column(
              children: [
                const SearchBarWidget(
                  hintText: 'Search properties, areas, or agents',
                  showFilterIcon: true,
                ),
                const SizedBox(height: 8),
                QuickSearchTagsWidget(
                  latitude: _currentCenter?.latitude,
                  longitude: _currentCenter?.longitude,
                ),
              ],
            ),
          ),
          const Divider(height: 0.5, thickness: 0.5),
          Expanded(
            child: _initialCenter == null
                ? const LoadingIndicatorView(message: 'Loading map...')
                : Stack(
                    children: [
                      CribsMapView(
                        key: _mapKey,
                        initialCenter: _initialCenter!,
                        agents: _agents,
                        selectedAgent: _selectedAgent,
                        isLoading: _isLoading,
                        onAgentSelected: (agent) =>
                            setState(() => _selectedAgent = agent),
                        onSearchArea: _fetchAgents,
                        onCameraTargetChanged: (center) =>
                            _currentCenter = center,
                        onMyLocationPressed: _centerOnUserLocation,
                        onToggleFullScreen: () {
                          AppNavigator.push(
                            context,
                            MapFullscreenPage(
                              initialCenter:
                                  _currentCenter ?? _initialCenter!,
                              initialAgents: _agents,
                            ),
                          );
                        },
                      ),
                      if (_selectedAgent != null)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: MapAgentPreviewCard(
                            agent: _selectedAgent!,
                            onClose: () =>
                                setState(() => _selectedAgent = null),
                            onViewProfile: () =>
                                _showAgentProfile(_selectedAgent!),
                            onChat: () => _openChatWithAgent(_selectedAgent!),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
