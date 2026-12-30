import 'dart:async';
import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/core/navigation/app_navigator.dart';
import 'package:cribs_arena/core/utils/formatters.dart';
import 'package:cribs_arena/exceptions/network_exception.dart';
import 'package:cribs_arena/helpers/chat_helper.dart';
import 'package:cribs_arena/models/agent.dart';
import 'package:cribs_arena/models/property.dart';
import 'package:cribs_arena/models/review.dart';
import 'package:cribs_arena/provider/user_provider.dart';
import 'package:cribs_arena/screens/booking/booking_screen.dart';
import 'package:cribs_arena/screens/chat/conversation.dart';
import 'package:cribs_arena/screens/property/property_details_screen.dart';
import 'package:cribs_arena/screens/property/property_list_screen.dart';
import 'package:cribs_arena/screens/review/review_screen.dart';
import 'package:cribs_arena/services/chat_service.dart';
import 'package:cribs_arena/services/property_service.dart';
import 'package:cribs_arena/services/review_service.dart';
import 'package:cribs_arena/services/saved_agent_service.dart';
import 'package:cribs_arena/utils/error_handler.dart';
import 'package:cribs_arena/utils/snackbar_helper.dart';
import 'package:cribs_arena/widgets/app_network_image.dart';
import 'package:cribs_arena/widgets/content_card.dart';
import 'package:cribs_arena/widgets/state_views.dart';
import 'package:cribs_arena/widgets/status_badge.dart';
import 'package:cribs_arena/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flash/flash.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

const String kDefaultProfileImage = 'assets/images/default_profile.jpg';
const int kReviewMaxCharsForSummary = 110;

class AgentProfileViewModel extends ChangeNotifier {
  final Agent agent;
  final UserProvider userProvider;

  final _propertyService = PropertyService();
  final _savedAgentService = SavedAgentService();
  final _chatService = ChatService();
  final _reviewService = ReviewService();

  List<Property> _agentProperties = [];
  List<Property> get agentProperties => _agentProperties;

  List<Review> _reviews = [];
  List<Review> get reviews => _reviews;

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  String? _propertiesError;
  String? get propertiesError => _propertiesError;

  String? _reviewsError;
  String? get reviewsError => _reviewsError;

  bool _isSavedAgent = false;
  bool get isSavedAgent => _isSavedAgent;

  bool _saving = false;
  bool get saving => _saving;

  bool _isCreatingChat = false;
  bool get isCreatingChat => _isCreatingChat;

  late final String memberSinceYear;
  late final List<String> activeAreas;

  AgentProfileViewModel({required this.agent, required this.userProvider}) {
    memberSinceYear = _formatMemberSince(agent.memberSince);
    activeAreas = _parseActiveAreas(agent.activeAreas);
  }

  void init() {
    Future.microtask(() async {
      _isLoading = true;
      notifyListeners();

      await Future.wait([
        _fetchAgentProperties(),
        _fetchReviews(),
        _initSavedStatus(),
      ]);

      _isLoading = false;
      notifyListeners();
    });
  }

  void _handleError(Object e, Function(String) setError) {
    final msg = e is NetworkException
        ? (e.isConnectionError ? 'No internet connection' : e.message)
        : e.toString();
    setError(msg);
    notifyListeners();
  }

  Future<void> _fetchAgentProperties() async {
    if (agent.agentId.isEmpty) {
      _propertiesError = 'Agent ID is missing, cannot load properties.';
      notifyListeners();
      return;
    }

    try {
      final properties = await _propertyService
          .getPropertiesByAgentId(agent.agentId)
          .timeout(const Duration(seconds: 15));
      _agentProperties = properties;
      _propertiesError = null;
    } catch (e) {
      debugPrint('Error fetching agent properties: $e');
      _handleError(
          e, (msg) => _propertiesError = 'Failed to load properties: $msg');
    }
  }

  Future<void> _fetchReviews() async {
    try {
      final agentLookup = agent.agentId.isNotEmpty ? agent.agentId : agent.id;
      final reviewsData = await _reviewService.getAgentReviews(agentLookup);
      _reviews = reviewsData.map((data) => Review.fromJson(data)).toList();
      _reviewsError = null;
    } catch (e) {
      debugPrint('Error fetching reviews: $e');
      _handleError(e, (msg) => _reviewsError = 'Failed to load reviews: $msg');
    }
  }

  Future<void> refreshReviews() async {
    await _fetchReviews();
    notifyListeners();
  }

  Future<void> _initSavedStatus() async {
    try {
      _isSavedAgent = await _savedAgentService.isAgentSaved(agent.agentId);
    } catch (e) {
      debugPrint('Error initializing saved status: $e');
    }
  }

  Future<void> toggleSaveAgent(BuildContext context) async {
    if (_saving) return;

    _saving = true;
    notifyListeners();

    try {
      if (_isSavedAgent) {
        await _savedAgentService.unsaveAgent(agent.agentId);
        _isSavedAgent = false;
        if (context.mounted) {
          SnackbarHelper.showInfo(context, 'Agent unsaved',
              position: FlashPosition.bottom);
        }
      } else {
        await _savedAgentService.saveAgent(agent.agentId);
        _isSavedAgent = true;
        if (context.mounted) {
          SnackbarHelper.showInfo(context, 'Agent saved',
              position: FlashPosition.bottom);
        }
      }
    } catch (e) {
      if (context.mounted) {
        SnackbarHelper.showError(context, ErrorHandler.getErrorMessage(e),
            position: FlashPosition.bottom);
      }
      debugPrint('Error toggling save agent: $e');
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  Future<void> startChat(BuildContext context) async {
    if (_isCreatingChat) return;

    _isCreatingChat = true;
    notifyListeners();

    try {
      final rawUserId = userProvider.user?['user_id']?.toString();
      if (rawUserId == null || rawUserId.isEmpty) {
        throw Exception('Please log in to start a conversation.');
      }

      final userId = 'user_$rawUserId';
      final agentId = 'agent_${agent.agentId}';
      final userName = userProvider.user?['full_name']?.toString() ??
          userProvider.user?['name']?.toString() ??
          'User';

      final userAvatarUrl = ChatHelper.getFullImageUrl(
          userProvider.user?['profile_picture_url']?.toString());
      final agentAvatarUrl = ChatHelper.getFullImageUrl(agent.profileImage);

      final conversationId = await _chatService.findOrCreateConversation(
        userId: userId,
        agentId: agentId,
        userName: userName,
        userAvatar: userAvatarUrl,
        agentName: agent.fullName,
        agentAvatar: agentAvatarUrl,
        tags: ['Profile Inquiry'],
      );

      if (context.mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => ConversationScreen(
              conversationId: conversationId,
              otherParticipantId: agentId,
              agentName: agent.fullName,
              agentImageUrl: agentAvatarUrl,
              initialMessage:
                  'Hi ${agent.firstName ?? agent.fullName}! I would like to know more about your services.',
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error starting chat from agent profile: $e');
      if (context.mounted) {
        SnackbarHelper.showError(context, ErrorHandler.getErrorMessage(e),
            position: FlashPosition.bottom);
      }
    } finally {
      _isCreatingChat = false;
      notifyListeners();
    }
  }

  String _formatMemberSince(String? memberSince) {
    if (memberSince == null || memberSince.isEmpty) return 'N/A';
    try {
      return DateTime.parse(memberSince).year.toString();
    } catch (_) {
      return 'N/A';
    }
  }

  List<String> _parseActiveAreas(List<String>? activeAreas) {
    if (activeAreas == null || activeAreas.isEmpty) return [];
    return activeAreas.where((e) => e.trim().isNotEmpty).toList();
  }

  @override
  void dispose() {
    _propertyService.dispose();
    _savedAgentService.dispose();
    _reviewService.dispose();
    super.dispose();
  }
}

class AgentProfileBottomSheet extends StatelessWidget {
  final Agent agent;

  const AgentProfileBottomSheet({super.key, required this.agent});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AgentProfileViewModel(
        agent: agent,
        userProvider: Provider.of<UserProvider>(context, listen: false),
      )..init(),
      child: const _AgentProfileView(),
    );
  }
}

class _AgentProfileView extends StatelessWidget {
  const _AgentProfileView();

  @override
  Widget build(BuildContext context) {
    final viewModel = Provider.of<AgentProfileViewModel>(context);
    final agent = viewModel.agent;

    return DraggableScrollableSheet(
      initialChildSize: 0.86,
      minChildSize: 0.55,
      maxChildSize: 0.96,
      expand: false,
      builder: (_, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              // Drag handle & close header
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 12, 8),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                  border: Border(
                    bottom: BorderSide(
                      color: AppColors.border,
                      width: AppDimens.borderWidth,
                    ),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.borderMedium,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Agent Profile', style: AppTextStyles.h3),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(
                            FeatherIcons.x,
                            size: 20,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                  children: [
                    _AgentSummaryCard(viewModel: viewModel),
                    const SizedBox(height: 12),
                    _BioCard(agent: agent),
                    const SizedBox(height: 12),
                    _ActiveAreasCard(activeAreas: viewModel.activeAreas),
                    const SizedBox(height: 12),
                    const _TestimonialsCard(),
                    const SizedBox(height: 12),
                    _ListedPropertiesCard(agent: agent),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AgentSummaryCard extends StatelessWidget {
  final AgentProfileViewModel viewModel;

  const _AgentSummaryCard({required this.viewModel});

  @override
  Widget build(BuildContext context) {
    final agent = viewModel.agent;
    final fullName =
        agent.fullName.isNotEmpty ? agent.fullName : 'Verified Agent';
    final isOnline = agent.loginStatus == 1;
    final experience = (agent.experienceYears ?? 0) > 0
        ? '${agent.experienceYears} yrs exp'
        : 'Verified Partner';
    final fee = (agent.bookingFees != null && agent.bookingFees! > 0)
        ? AppFormatters.formatCompactNaira(agent.bookingFees!)
        : null;

    return ContentCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.border,
                        width: AppDimens.borderWidth,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: AppNetworkImage.avatar(
                      imagePath: agent.profileImage,
                      width: 68,
                      height: 68,
                    ),
                  ),
                  Positioned(
                    right: 1,
                    bottom: 1,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: isOnline ? AppColors.success : AppColors.textMuted,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.surface, width: 2),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            fullName,
                            style: AppTextStyles.h2.copyWith(fontSize: 19),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        StatusBadge(
                          text: agent.role?.isNotEmpty == true
                              ? agent.role!
                              : 'Agent',
                          color: AppColors.primary,
                          icon: FeatherIcons.user,
                        ),
                        if (agent.isLicensed == true)
                          const StatusBadge(
                            text: 'Licensed',
                            color: AppColors.success,
                            icon: FeatherIcons.shield,
                          ),
                        if (fee != null)
                          StatusBadge(
                            text: 'Fee $fee',
                            color: AppColors.textSecondary,
                            backgroundColor: AppColors.surfaceSubtle,
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          FeatherIcons.mapPin,
                          size: 13,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${agent.area ?? 'Location not set'} · $experience',
                            style: AppTextStyles.bodySmall
                                .copyWith(color: AppColors.textSecondary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Clean 3-column metrics strip
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(AppDimens.radius),
              border: Border.all(
                color: AppColors.border,
                width: AppDimens.borderWidth,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _StatColumn(
                    icon: FeatherIcons.trendingUp,
                    value: '${agent.totalSales ?? 0}',
                    label: 'Sales',
                  ),
                ),
                Container(
                    width: AppDimens.borderWidth,
                    height: 30,
                    color: AppColors.border),
                Expanded(
                  child: _StatColumn(
                    icon: FeatherIcons.star,
                    value:
                        '${(agent.averageRating ?? 0.0).toStringAsFixed(1)} (${agent.totalReviews ?? 0})',
                    label: 'Rating',
                  ),
                ),
                Container(
                    width: AppDimens.borderWidth,
                    height: 30,
                    color: AppColors.border),
                Expanded(
                  child: _StatColumn(
                    icon: FeatherIcons.calendar,
                    value: viewModel.memberSinceYear,
                    label: 'Joined',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Compact action row: Chat + Book pills with save action aligned right
          Row(
            children: [
              FilledButton.icon(
                onPressed: viewModel.isCreatingChat
                    ? null
                    : () => viewModel.startChat(context),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.textInverse,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 9,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                  ),
                  textStyle: AppTextStyles.button.copyWith(fontSize: 13),
                ),
                icon: viewModel.isCreatingChat
                    ? const CustomLoadingIndicator(
                        size: 14,
                        strokeWidth: 2,
                        color: AppColors.textInverse,
                        backgroundColor: Colors.transparent,
                      )
                    : const Icon(FeatherIcons.messageCircle, size: 15),
                label: Text(viewModel.isCreatingChat ? 'Opening...' : 'Chat'),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => BookingScreen(agent: agent),
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryDark,
                  backgroundColor: AppColors.surfaceSubtle,
                  side: const BorderSide(
                    color: AppColors.border,
                    width: AppDimens.borderWidthMedium,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 9,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                  ),
                  textStyle: AppTextStyles.button.copyWith(fontSize: 13),
                ),
                icon: const Icon(FeatherIcons.calendar, size: 15),
                label: const Text('Book'),
              ),
              const Spacer(),
              InkWell(
                borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                onTap: viewModel.saving
                    ? null
                    : () => viewModel.toggleSaveAgent(context),
                child: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: viewModel.isSavedAgent
                        ? AppColors.primaryLight
                        : AppColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                    border: Border.all(
                      color: viewModel.isSavedAgent
                          ? AppColors.primary
                          : AppColors.border,
                      width: AppDimens.borderWidth,
                    ),
                  ),
                  child: viewModel.saving
                      ? const CustomLoadingIndicator(
                          size: 16,
                          strokeWidth: 2,
                        )
                      : Icon(
                          viewModel.isSavedAgent
                              ? Icons.bookmark_rounded
                              : FeatherIcons.bookmark,
                          size: 17,
                          color: viewModel.isSavedAgent
                              ? AppColors.primary
                              : AppColors.textSecondary,
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _StatColumn({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: AppColors.primary),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                value,
                style: AppTextStyles.h3.copyWith(fontSize: 14),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(fontSize: 11),
        ),
      ],
    );
  }
}

class _BioCard extends StatelessWidget {
  final Agent agent;

  const _BioCard({required this.agent});

  @override
  Widget build(BuildContext context) {
    final bio = agent.bio?.trim() ?? '';
    return ContentCard(
      title: 'About',
      child: Text(
        bio.isEmpty ? 'No biography provided by this agent yet.' : bio,
        style: AppTextStyles.bodyMedium.copyWith(
          color: bio.isEmpty ? AppColors.textMuted : AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _ActiveAreasCard extends StatelessWidget {
  final List<String> activeAreas;

  const _ActiveAreasCard({required this.activeAreas});

  @override
  Widget build(BuildContext context) {
    return ContentCard(
      title: 'Active Areas',
      badgeCount: activeAreas.isEmpty ? null : activeAreas.length,
      child: activeAreas.isEmpty
          ? Text(
              'No active areas specified',
              style: AppTextStyles.bodySmall,
            )
          : Wrap(
              spacing: 8,
              runSpacing: 8,
              children: activeAreas.map((area) {
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                    border: Border.all(
                      color: AppColors.border,
                      width: AppDimens.borderWidth,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        FeatherIcons.mapPin,
                        size: 12,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        area,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }
}

class _TestimonialsCard extends StatefulWidget {
  const _TestimonialsCard();

  @override
  State<_TestimonialsCard> createState() => _TestimonialsCardState();
}

class _TestimonialsCardState extends State<_TestimonialsCard> {
  final Set<int> _expandedReviews = {};
  bool _showAllReviews = false;

  void _toggleExpanded(int reviewId) {
    setState(() {
      if (_expandedReviews.contains(reviewId)) {
        _expandedReviews.remove(reviewId);
      } else {
        _expandedReviews.add(reviewId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = Provider.of<AgentProfileViewModel>(context);
    final agent = viewModel.agent;

    return ContentCard(
      title: 'Reviews',
      badgeCount: viewModel.reviews.length,
      headerActions: [
        TextButton.icon(
          onPressed: () async {
            final submitted = await Navigator.of(context).push<bool>(
              MaterialPageRoute(
                builder: (_) => ReviewScreen(
                  agentId: agent.agentId,
                  agentName: agent.fullName,
                  agentImageUrl: agent.profileImage,
                ),
              ),
            );
            if (submitted == true) {
              viewModel.refreshReviews();
            }
          },
          icon: const Icon(FeatherIcons.edit3, size: 14),
          label: const Text('Write review'),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            visualDensity: VisualDensity.compact,
          ),
        ),
      ],
      child: _buildBody(viewModel),
    );
  }

  Widget _buildBody(AgentProfileViewModel viewModel) {
    if (viewModel.isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(child: CustomLoadingIndicator()),
      );
    }

    if (viewModel.reviewsError != null) {
      return ErrorStateView(
        message: viewModel.reviewsError!,
        onRetry: viewModel._fetchReviews,
      );
    }

    if (viewModel.reviews.isEmpty) {
      return Text(
        'No reviews yet. Be the first to review this agent.',
        style: AppTextStyles.bodySmall,
      );
    }

    final reviewsToShow =
        _showAllReviews ? viewModel.reviews : [viewModel.reviews.first];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...List.generate(reviewsToShow.length, (i) {
          final review = reviewsToShow[i];
          return Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
            child: _ReviewItem(
              review: review,
              isExpanded: _expandedReviews.contains(review.id),
              onToggle: () => _toggleExpanded(review.id),
            ),
          );
        }),
        if (viewModel.reviews.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Center(
              child: TextButton(
                onPressed: () {
                  setState(() => _showAllReviews = !_showAllReviews);
                },
                child: Text(
                  _showAllReviews
                      ? 'Show less'
                      : 'See all reviews (${viewModel.reviews.length})',
                  style: AppTextStyles.button.copyWith(
                    color: AppColors.primary,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ReviewItem extends StatelessWidget {
  final Review review;
  final bool isExpanded;
  final VoidCallback onToggle;

  const _ReviewItem({
    required this.review,
    required this.isExpanded,
    required this.onToggle,
  });

  String _formatDate(String dateString) {
    try {
      return DateFormat('d MMM yyyy').format(DateTime.parse(dateString));
    } catch (_) {
      return dateString;
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = review.reviewText;
    final isLongText = text.length > kReviewMaxCharsForSummary;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(AppDimens.radius),
        border: Border.all(
          color: AppColors.border,
          width: AppDimens.borderWidth,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppNetworkImage.avatar(
            imagePath: review.userPhotoUrl,
            width: 36,
            height: 36,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        review.userName,
                        style: AppTextStyles.h3.copyWith(fontSize: 13.5),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      _formatDate(review.createdAt),
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: List.generate(5, (index) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 2),
                      child: Icon(
                        FeatherIcons.star,
                        size: 12,
                        color: index < review.rating
                            ? AppColors.warning
                            : AppColors.borderMedium,
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 6),
                Text(
                  text,
                  maxLines: isExpanded ? null : 2,
                  overflow:
                      isExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
                if (isLongText)
                  GestureDetector(
                    onTap: onToggle,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        isExpanded ? 'Read less' : 'Read more',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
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

class _ListedPropertiesCard extends StatelessWidget {
  final Agent agent;

  const _ListedPropertiesCard({required this.agent});

  @override
  Widget build(BuildContext context) {
    final viewModel = Provider.of<AgentProfileViewModel>(context);

    return ContentCard(
      title: 'Listed Properties',
      badgeCount: viewModel.agentProperties.length,
      onViewAll: viewModel.agentProperties.isEmpty
          ? null
          : () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PropertyListScreen(
                    agentId: agent.agentId,
                    agentName: agent.fullName,
                  ),
                ),
              );
            },
      child: _buildBody(viewModel),
    );
  }

  Widget _buildBody(AgentProfileViewModel viewModel) {
    if (viewModel.isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CustomLoadingIndicator()),
      );
    }

    if (viewModel.propertiesError != null) {
      return ErrorStateView(
        message: viewModel.propertiesError!,
        onRetry: viewModel._fetchAgentProperties,
      );
    }

    if (viewModel.agentProperties.isEmpty) {
      return Text(
        'No properties listed by this agent yet.',
        style: AppTextStyles.bodySmall,
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: viewModel.agentProperties.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, index) => AgentListedPropertyTile(
        property: viewModel.agentProperties[index],
      ),
    );
  }
}

/// Compact horizontal split card (50% image left, 50% details right) sized
/// purely by available width and adaptive padding without fixed height/width.
class AgentListedPropertyTile extends StatelessWidget {
  final Property property;

  const AgentListedPropertyTile({super.key, required this.property});

  void _openDetails(BuildContext context) {
    AppNavigator.push(
      context,
      PropertyDetailsScreen(property: property, isOwner: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String? primaryImage =
        property.images.isNotEmpty ? property.images.first : null;
    final priceText = property.price > 0
        ? AppFormatters.formatCompactNaira(property.price)
        : 'Negotiable';

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final halfWidth = availableWidth * 0.5;
        final padH = (availableWidth * 0.032).clamp(8.0, 14.0);
        final padV = (availableWidth * 0.024).clamp(7.0, 12.0);
        final compactGap = (availableWidth * 0.012).clamp(3.0, 6.0);

        return Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppDimens.radius),
          child: InkWell(
            onTap: () => _openDetails(context),
            borderRadius: BorderRadius.circular(AppDimens.radius),
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppDimens.radius),
                border: Border.all(
                  color: AppColors.border,
                  width: AppDimens.borderWidth,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  Row(
                    children: [
                      const Expanded(child: SizedBox.shrink()),
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(padH, padV, padH, padV),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (property.listingType.isNotEmpty) ...[
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: padH * 0.65,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryLight,
                                    borderRadius: BorderRadius.circular(
                                      AppDimens.radiusPill,
                                    ),
                                  ),
                                  child: Text(
                                    property.listingType,
                                    style: AppTextStyles.caption.copyWith(
                                      color: AppColors.primaryDark,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                SizedBox(height: compactGap),
                              ],
                              Text(
                                property.title,
                                style: AppTextStyles.h3.copyWith(fontSize: 13.5),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              SizedBox(height: compactGap * 0.6),
                              Row(
                                children: [
                                  const Icon(
                                    FeatherIcons.mapPin,
                                    size: 11,
                                    color: AppColors.textMuted,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      property.location,
                                      style: AppTextStyles.caption.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: compactGap),
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      priceText,
                                      style: AppTextStyles.h3.copyWith(
                                        color: AppColors.primary,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  SizedBox(width: padH * 0.5),
                                  Text(
                                    '${property.beds}bd • ${property.baths}ba',
                                    style: AppTextStyles.caption.copyWith(
                                      color: AppColors.textMuted,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  Positioned(
                    top: 0,
                    bottom: 0,
                    left: 0,
                    width: halfWidth,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        AppNetworkImage(
                          imagePath: primaryImage,
                          isProperty: true,
                          fit: BoxFit.cover,
                        ),
                        if (property.type.isNotEmpty)
                          Positioned(
                            top: padV * 0.75,
                            left: padH * 0.75,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: padH * 0.65,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.62),
                                borderRadius: BorderRadius.circular(
                                  AppDimens.radiusPill,
                                ),
                              ),
                              child: Text(
                                property.type,
                                style: AppTextStyles.caption.copyWith(
                                  color: AppColors.textInverse,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
