import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/models/agent.dart';
import 'package:cribs_arena/models/property.dart';
import 'package:cribs_arena/screens/saved/agent.dart';
import 'package:cribs_arena/screens/saved/property.dart';
import 'package:cribs_arena/services/saved_agent_service.dart';
import 'package:cribs_arena/services/saved_property_service.dart';
import 'package:cribs_arena/utils/snackbar_helper.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/segmented_pill_bar.dart';
import 'package:cribs_arena/widgets/state_views.dart';
import 'package:cribs_arena/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flash/flash.dart';
import 'package:flutter/material.dart';

class SavedPropertyScreen extends StatefulWidget {
  const SavedPropertyScreen({super.key});

  @override
  State<SavedPropertyScreen> createState() => _SavedPropertyScreenState();
}

class _SavedPropertyScreenState extends State<SavedPropertyScreen> {
  final ScrollController _scrollController = ScrollController();

  int _selectedTabIndex = 0;

  List<Property> _savedProperties = [];
  bool _isLoadingProperties = true;
  bool _isLoadingMoreProperties = false;
  int _propertiesPage = 1;
  int _propertiesLastPage = 1;
  String _propertiesError = '';

  List<Agent> _savedAgents = [];
  bool _isLoadingAgents = true;
  String _agentsError = '';

  final SavedPropertyService _savedPropertyService = SavedPropertyService();
  final SavedAgentService _savedAgentService = SavedAgentService();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _fetchAll();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _savedPropertyService.dispose();
    _savedAgentService.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_selectedTabIndex != 1 || !_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 240 &&
        !_isLoadingProperties &&
        !_isLoadingMoreProperties &&
        _propertiesPage < _propertiesLastPage) {
      _fetchSavedProperties(page: _propertiesPage + 1);
    }
  }

  Future<void> _fetchAll() async {
    await Future.wait([
      _fetchSavedProperties(page: 1),
      _fetchSavedAgents(),
    ]);
  }

  Future<void> _fetchSavedProperties({int page = 1}) async {
    final isFirst = page == 1;
    setState(() {
      if (isFirst) {
        _isLoadingProperties = true;
        _propertiesError = '';
      } else {
        _isLoadingMoreProperties = true;
      }
    });

    try {
      final apiResponse =
          await _savedPropertyService.getSavedProperties(page: page);
      if (!mounted) return;
      setState(() {
        _propertiesPage = apiResponse.currentPage;
        _propertiesLastPage = apiResponse.lastPage;
        _savedProperties = isFirst
            ? apiResponse.data
            : [..._savedProperties, ...apiResponse.data];
        _isLoadingProperties = false;
        _isLoadingMoreProperties = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _propertiesError = getErrorMessage(e);
        _isLoadingProperties = false;
        _isLoadingMoreProperties = false;
      });
    }
  }

  Future<void> _fetchSavedAgents() async {
    setState(() {
      _isLoadingAgents = true;
      _agentsError = '';
    });
    try {
      final agents = await _savedAgentService.getSavedAgents();
      if (!mounted) return;
      setState(() {
        _savedAgents = agents;
        _isLoadingAgents = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _agentsError = getErrorMessage(e);
        _isLoadingAgents = false;
      });
    }
  }

  Future<void> _removeProperty(Property property) async {
    try {
      await _savedPropertyService.unsaveProperty(property.propertyId);
      if (!mounted) return;
      setState(() {
        _savedProperties
            .removeWhere((p) => p.propertyId == property.propertyId);
      });
    } catch (e) {
      if (!mounted) return;
      SnackbarHelper.showError(
        context,
        getErrorMessage(e),
        position: FlashPosition.bottom,
      );
    }
  }

  Future<void> _removeAgent(Agent agent) async {
    try {
      await _savedAgentService.unsaveAgent(agent.agentId);
      if (!mounted) return;
      setState(() {
        _savedAgents.removeWhere((a) => a.agentId == agent.agentId);
      });
      SnackbarHelper.showInfo(
        context,
        '${agent.fullName.isNotEmpty ? agent.fullName : 'Agent'} removed from saved',
        position: FlashPosition.bottom,
      );
    } catch (e) {
      if (!mounted) return;
      SnackbarHelper.showError(
        context,
        getErrorMessage(e),
        position: FlashPosition.bottom,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          AppHeaderBar(
            title: 'Saved',
            showBack: false,
            showScheduleAndNotifications: true,
            bottom: SegmentedPillBar(
              padding: EdgeInsets.fromLTRB(
                AppDimens.horizontalPadding(context),
                0,
                AppDimens.horizontalPadding(context),
                10,
              ),
              items: [
                SegmentTabItem(
                  label: 'Agents',
                  icon: FeatherIcons.users,
                  badgeCount: _savedAgents.length,
                ),
                SegmentTabItem(
                  label: 'Properties',
                  icon: FeatherIcons.home,
                  badgeCount: _savedProperties.length,
                ),
              ],
              selectedIndex: _selectedTabIndex,
              onChanged: (index) => setState(() => _selectedTabIndex = index),
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final bool centerTabContent = _selectedTabIndex == 0
                    ? (!_isLoadingAgents &&
                        (_agentsError.isNotEmpty || _savedAgents.isEmpty))
                    : (!_isLoadingProperties &&
                        (_propertiesError.isNotEmpty ||
                            _savedProperties.isEmpty));
                final minContentHeight = (constraints.maxHeight -
                        (AppDimens.screenPaddingV * 2))
                    .clamp(0.0, double.infinity);

                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: _fetchAll,
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: AppDimens.adaptiveScreenInsets(context),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: minContentHeight),
                      child: Column(
                        mainAxisAlignment: centerTabContent
                            ? MainAxisAlignment.center
                            : MainAxisAlignment.start,
                        children: [
                          _selectedTabIndex == 0
                              ? AgentTab(
                                  agents: _savedAgents,
                                  isLoading: _isLoadingAgents,
                                  error: _agentsError,
                                  onRemove: _removeAgent,
                                  onRefresh: _fetchAll,
                                )
                              : PropertyTab(
                                  properties: _savedProperties,
                                  isLoading: _isLoadingProperties,
                                  error: _propertiesError,
                                  onRemove: _removeProperty,
                                  onRefresh: () =>
                                      _fetchSavedProperties(page: 1),
                                ),
                          if (_selectedTabIndex == 1 &&
                              _isLoadingMoreProperties)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: LoadingIndicatorView(),
                      ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
