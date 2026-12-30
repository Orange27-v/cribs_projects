import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/segmented_pill_bar.dart';
import 'package:cribs_agents/widgets/shimmer_box.dart';
import 'package:cribs_agents/widgets/state_views.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:cribs_agents/screens/agents/user_widgets/searchbar.dart';
import 'package:cribs_agents/models/lead.dart';
import 'package:cribs_agents/models/follower.dart';
import 'package:cribs_agents/screens/leads/components/lead_card.dart';
import 'package:cribs_agents/screens/leads/components/follower_card.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:cribs_agents/services/leads_service.dart';
import 'package:cribs_agents/services/chat_service.dart';
import 'package:cribs_agents/services/agent_profile_service.dart';
import 'package:cribs_agents/screens/chat/conversation.dart';

class LeadsScreen extends StatefulWidget {
  const LeadsScreen({super.key});

  @override
  State<LeadsScreen> createState() => _LeadsScreenState();
}

class _LeadsScreenState extends State<LeadsScreen> {
  final LeadsService _leadsService = LeadsService();
  final ChatService _chatService = ChatService();
  final AgentProfileService _agentProfileService = AgentProfileService();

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
    if (mounted) {
      if (result['success']) {
        final List<dynamic> data = result['data'];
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
  }

  Future<void> _fetchFollowers() async {
    setState(() => _isLoadingFollowers = true);
    final result = await _leadsService.fetchFollowers();
    if (mounted) {
      if (result['success']) {
        final List<dynamic> data = result['data'] ?? [];
        setState(() {
          _followers = data.map((json) => Follower.fromJson(json)).toList();
          _isLoadingFollowers = false;
        });
      } else {
        setState(() => _isLoadingFollowers = false);
      }
    }
  }

  Future<void> _fetchAgentProfile() async {
    final result = await _agentProfileService.getAgentProfile();
    if (mounted && result['success']) {
      setState(() {
        _agentProfile = result['data'];
      });
    }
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

      debugPrint('💬 Starting chat from leads screen');
      debugPrint('   User ID: user_$userId');
      debugPrint('   Agent ID: agent_${agentData['agent_id']}');

      final conversationId = await _chatService.findOrCreateConversation(
        userId: 'user_$userId',
        agentId: 'agent_${agentData['agent_id']}',
        userName: userName,
        userAvatar: userAvatar,
        agentName: '${agentData['first_name']} ${agentData['last_name']}',
        agentAvatar: agentInfo['profile_picture_url'] ?? '',
      );

      debugPrint('✅ Conversation created/found: $conversationId');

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
      debugPrint('❌ Failed to start chat: $e');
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
          ? ListView.separated(
              padding: EdgeInsets.all(AppDimens.horizontalPadding(context)),
              itemCount: 5,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, __) => const SkeletonListRow(),
            )
          : leads.isEmpty
              ? SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 48),
                    child: EmptyStateView(
                      icon: FeatherIcons.home,
                      title: _searchQuery.isNotEmpty
                          ? 'No matching leads'
                          : 'No Saved Properties Yet',
                      subtitle: _searchQuery.isNotEmpty
                          ? 'Try a different name or property title.'
                          : 'When clients save your listings, they appear here ready to message.',
                    ),
                  ),
                )
              : ListView.builder(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppDimens.horizontalPadding(context),
                    vertical: 10,
                  ),
                  itemCount: leads.length,
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemBuilder: (context, index) {
                    return LeadCard(
                      lead: leads[index],
                      onChatPressed: () => _handleChatWithLead(leads[index]),
                    );
                  },
                ),
    );
  }

  Widget _buildFollowersList() {
    final followers = _filteredFollowers;
    return CustomRefreshIndicator(
      onRefresh: _fetchFollowers,
      child: _isLoadingFollowers
          ? ListView.separated(
              padding: EdgeInsets.all(AppDimens.horizontalPadding(context)),
              itemCount: 5,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, __) => const SkeletonListRow(),
            )
          : followers.isEmpty
              ? SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 48),
                    child: EmptyStateView(
                      icon: FeatherIcons.users,
                      title: _searchQuery.isNotEmpty
                          ? 'No matching followers'
                          : 'No Followers Yet',
                      subtitle: _searchQuery.isNotEmpty
                          ? 'Try searching for a different client name.'
                          : 'Clients who favorite your agent profile appear here.',
                    ),
                  ),
                )
              : ListView.builder(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppDimens.horizontalPadding(context),
                    vertical: 10,
                  ),
                  itemCount: followers.length,
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemBuilder: (context, index) {
                    return FollowerCard(
                      follower: followers[index],
                      onChatPressed: () =>
                          _handleChatWithFollower(followers[index]),
                    );
                  },
                ),
    );
  }
}
