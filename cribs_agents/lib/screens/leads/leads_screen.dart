import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/models/follower.dart';
import 'package:cribs_agents/models/lead.dart';
import 'package:cribs_agents/models/property.dart';
import 'package:cribs_agents/screens/agents/user_widgets/searchbar.dart';
import 'package:cribs_agents/screens/chat/conversation.dart';
import 'package:cribs_agents/screens/leads/components/follower_card.dart';
import 'package:cribs_agents/screens/leads/components/lead_card.dart';
import 'package:cribs_agents/screens/properties/view_property_screen.dart';
import 'package:cribs_agents/services/agent_profile_service.dart';
import 'package:cribs_agents/services/chat_service.dart';
import 'package:cribs_agents/services/leads_service.dart';
import 'package:cribs_agents/services/property_service.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/segmented_pill_bar.dart';
import 'package:cribs_agents/widgets/shimmer_box.dart';
import 'package:cribs_agents/widgets/state_views.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

class LeadsScreen extends StatefulWidget {
  final LeadsService? leadsService;
  final ChatService? chatService;
  final AgentProfileService? agentProfileService;
  final PropertyService? propertyService;

  const LeadsScreen({
    super.key,
    this.leadsService,
    this.chatService,
    this.agentProfileService,
    this.propertyService,
  });

  @override
  State<LeadsScreen> createState() => _LeadsScreenState();
}

class _LeadsScreenState extends State<LeadsScreen> {
  late final LeadsService _leadsService;
  late final ChatService _chatService;
  late final AgentProfileService _agentProfileService;

  // Tab & search state
  int _selectedTabIndex = 0;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  // Saved Properties (Leads)
  List<Lead> _activeLeads = [];
  bool _isLoadingLeads = true;

  // Followers
  List<Follower> _followers = [];
  bool _isLoadingFollowers = true;

  Map<String, dynamic>? _agentProfile;

  @override
  void initState() {
    super.initState();
    _leadsService = widget.leadsService ?? LeadsService();
    _chatService = widget.chatService ?? ChatService();
    _agentProfileService = widget.agentProfileService ?? AgentProfileService();
    _fetchData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Lead> get _filteredLeads {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return _activeLeads;
    return _activeLeads.where((lead) {
      final userName = lead.user?.fullName.toLowerCase() ?? '';
      final propertyTitle = lead.property?.title.toLowerCase() ?? '';
      final propertyAddr = lead.property?.address.toLowerCase() ?? '';
      return userName.contains(q) ||
          propertyTitle.contains(q) ||
          propertyAddr.contains(q);
    }).toList();
  }

  List<Follower> get _filteredFollowers {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return _followers;
    return _followers.where((follower) {
      final userName = follower.user?.fullName.toLowerCase() ?? '';
      final email = follower.user?.email?.toLowerCase() ?? '';
      return userName.contains(q) || email.contains(q);
    }).toList();
  }

  Future<void> _fetchData() async {
    await Future.wait([
      _fetchLeads(),
      _fetchFollowers(),
      _fetchAgentProfile(),
    ]);
  }

  Future<void> _fetchLeads() async {
    setState(() => _isLoadingLeads = true);
    final result = await _leadsService.fetchLeads();
    if (!mounted) return;
    if (result['success'] == true) {
      final List<dynamic> data = (result['data'] as List?) ?? const [];
      setState(() {
        _activeLeads = data.map((json) => Lead.fromJson(json)).toList();
        _isLoadingLeads = false;
      });
    } else {
      setState(() => _isLoadingLeads = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message'] ?? 'Failed to fetch leads')),
      );
    }
  }

  Future<void> _fetchFollowers() async {
    setState(() => _isLoadingFollowers = true);
    final result = await _leadsService.fetchFollowers();
    if (!mounted) return;
    if (result['success'] == true) {
      final List<dynamic> data = (result['data'] as List?) ?? const [];
      setState(() {
        _followers = data.map((json) => Follower.fromJson(json)).toList();
        _isLoadingFollowers = false;
      });
    } else {
      setState(() => _isLoadingFollowers = false);
    }
  }

  Future<void> _fetchAgentProfile() async {
    final result = await _agentProfileService.getAgentProfile();
    if (mounted && result['success'] == true) {
      setState(() {
        _agentProfile = result['data'];
      });
    }
  }

  void _openPropertyDetails(Lead lead) {
    final leadProp = lead.property;
    if (leadProp == null) return;

    final int numericAgentId = int.tryParse(
          _agentProfile?['data']?['agent']?['agent_id']?.toString() ?? '',
        ) ??
        0;
    final String propertyPublicId = leadProp.id != 0
        ? leadProp.id.toString()
        : lead.propertyId.toString();
    final double parsedPrice =
        double.tryParse(leadProp.price.replaceAll(',', '')) ?? 0.0;
    final String? coverUrl = leadProp.mainImageUrl;

    final propertySnapshot = Property(
      id: leadProp.id,
      propertyId: propertyPublicId,
      agentId: numericAgentId,
      title: leadProp.title,
      type: 'Property',
      location: leadProp.address,
      listingType: 'For Sale',
      price: parsedPrice,
      beds: 0,
      baths: 0,
      address: leadProp.address,
      images: coverUrl != null && coverUrl.isNotEmpty ? [coverUrl] : const [],
      status: 'Active',
      isFeatured: false,
      isVerified: false,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ViewPropertyScreen(
          property: propertySnapshot,
          propertyService: widget.propertyService,
        ),
      ),
    );
  }

  void _handleChatWithLead(Lead lead) async {
    if (_agentProfile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Agent profile not loaded yet')),
      );
      return;
    }

    final user = lead.user;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User information missing')),
      );
      return;
    }

    await _startChat(
      userId: user.userId,
      userName: user.fullName,
      userAvatar: user.profilePictureUrl ?? '',
    );
  }

  void _handleChatWithFollower(Follower follower) async {
    if (_agentProfile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Agent profile not loaded yet')),
      );
      return;
    }

    final user = follower.user;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User information missing')),
      );
      return;
    }

    await _startChat(
      userId: user.userId,
      userName: user.fullName,
      userAvatar: user.profilePictureUrl ?? '',
    );
  }

  Future<void> _startChat({
    required int userId,
    required String userName,
    required String userAvatar,
  }) async {
    try {
      final data = _agentProfile!['data'];
      if (data == null) {
        throw Exception('Agent profile data is null');
      }

      final agentData = data['agent'];
      final agentInfo = data['agent_information'];

      if (agentData == null || agentInfo == null) {
        throw Exception('Agent or agent information is missing');
      }

      final conversationId = await _chatService.findOrCreateConversation(
        userId: 'user_$userId',
        agentId: 'agent_${agentData['agent_id']}',
        userName: userName,
        userAvatar: userAvatar,
        agentName: '${agentData['first_name']} ${agentData['last_name']}',
        agentAvatar: agentInfo['profile_picture_url'] ?? '',
      );

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ConversationScreen(
              conversationId: conversationId,
              otherParticipantId: 'user_$userId',
              participantName: userName,
              participantImageUrl: userAvatar,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to start chat: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hPad = AppDimens.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppHeaderBar(
        title: 'Leads',
        showBack: false,
        showScheduleAndNotifications: true,
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 10),
            child: Column(
              children: [
                SearchBarWidget(
                  controller: _searchController,
                  debounceDuration: Duration.zero,
                  hintText: _selectedTabIndex == 0
                      ? 'Search lead by name or property'
                      : 'Search followers by name',
                  onChanged: (value) {
                    setState(() => _searchQuery = value);
                  },
                ),
                const SizedBox(height: 10),
                SegmentedPillBar(
                  items: [
                    SegmentTabItem(
                      label: 'Active Leads',
                      icon: FeatherIcons.bookmark,
                      badgeCount: _activeLeads.length,
                    ),
                    SegmentTabItem(
                      label: 'Followers',
                      icon: FeatherIcons.users,
                      badgeCount: _followers.length,
                    ),
                  ],
                  selectedIndex: _selectedTabIndex,
                  onChanged: (index) {
                    setState(() => _selectedTabIndex = index);
                  },
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _selectedTabIndex == 0
                ? _buildLeadsList()
                : _buildFollowersList(),
          ),
        ],
      ),
    );
  }

  Widget _buildLeadsList() {
    final leads = _filteredLeads;
    return CustomRefreshIndicator(
      onRefresh: _fetchLeads,
      child: _isLoadingLeads
          ? _buildTwoColumnSkeletonGrid()
          : leads.isEmpty
              ? _buildEmptyState(
                  icon: FeatherIcons.home,
                  title: _searchQuery.isNotEmpty
                      ? 'No matching leads'
                      : 'No Saved Properties Yet',
                  subtitle: _searchQuery.isNotEmpty
                      ? 'Try a different name or property title.'
                      : 'When clients save your listings, they appear here ready to message.',
                )
              : _buildTwoColumnGrid<Lead>(
                  items: leads,
                  itemBuilder: (lead) => LeadCard(
                    lead: lead,
                    onChatPressed: () => _handleChatWithLead(lead),
                    onPropertyTap: () => _openPropertyDetails(lead),
                  ),
                ),
    );
  }

  Widget _buildFollowersList() {
    final followers = _filteredFollowers;
    return CustomRefreshIndicator(
      onRefresh: _fetchFollowers,
      child: _isLoadingFollowers
          ? _buildTwoColumnSkeletonGrid()
          : followers.isEmpty
              ? _buildEmptyState(
                  icon: FeatherIcons.users,
                  title: _searchQuery.isNotEmpty
                      ? 'No matching followers'
                      : 'No Followers Yet',
                  subtitle: _searchQuery.isNotEmpty
                      ? 'Try searching for a different client name.'
                      : 'Clients who favorite your agent profile appear here.',
                )
              : _buildTwoColumnGrid<Follower>(
                  items: followers,
                  itemBuilder: (follower) => FollowerCard(
                    follower: follower,
                    onChatPressed: () => _handleChatWithFollower(follower),
                  ),
                ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.only(top: 48),
        child: EmptyStateView(
          icon: icon,
          title: title,
          subtitle: subtitle,
        ),
      ),
    );
  }

  Widget _buildTwoColumnSkeletonGrid() {
    final hPad = AppDimens.horizontalPadding(context);
    return ListView.builder(
      padding: EdgeInsets.all(hPad),
      itemCount: 3,
      itemBuilder: (_, __) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            for (int i = 0; i < 2; i++) ...[
              if (i > 0) const SizedBox(width: 12),
              Expanded(
                child: CardContainer(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerBox(
                        height: 84,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      const SizedBox(height: 10),
                      const ShimmerBox(height: 14, width: 96),
                      const SizedBox(height: 6),
                      const ShimmerBox(height: 12, width: 64),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Pairs cards cleanly in 2-column rows aligned to each card's natural content height.
  Widget _buildTwoColumnGrid<T>({
    required List<T> items,
    required Widget Function(T item) itemBuilder,
  }) {
    const int cols = 2;
    const double spacing = 12;
    final double hPad = AppDimens.horizontalPadding(context);
    final int rowCount = (items.length / cols).ceil();

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 12),
      itemCount: rowCount,
      itemBuilder: (context, rowIndex) {
        final int start = rowIndex * cols;
        final int end = (start + cols).clamp(0, items.length);

        return Padding(
          padding: EdgeInsets.only(
            bottom: rowIndex == rowCount - 1 ? 0 : spacing,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (int i = 0; i < cols; i++) ...[
                if (i > 0) const SizedBox(width: spacing),
                Expanded(
                  child: start + i < end
                      ? itemBuilder(items[start + i])
                      : const SizedBox(),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
