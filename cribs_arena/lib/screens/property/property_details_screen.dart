import 'dart:async';

import 'package:cribs_arena/constants.dart';
import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/core/navigation/app_navigator.dart';
import 'package:cribs_arena/core/utils/formatters.dart';
import 'package:cribs_arena/exceptions/network_exception.dart';
import 'package:cribs_arena/helpers/chat_helper.dart';
import 'package:cribs_arena/main.dart' as app_main;
import 'package:cribs_arena/models/property.dart';
import 'package:cribs_arena/provider/user_provider.dart';
import 'package:cribs_arena/screens/auth/login_screen.dart';
import 'package:cribs_arena/screens/booking/booking_screen.dart';
import 'package:cribs_arena/screens/chat/conversation.dart';
import 'package:cribs_arena/screens/property/property_list_screen.dart';
import 'package:cribs_arena/screens/property/widgets/full_screen_image_viewer.dart';
import 'package:cribs_arena/services/auth_service.dart';
import 'package:cribs_arena/services/chat_service.dart';
import 'package:cribs_arena/services/property_service.dart';
import 'package:cribs_arena/services/property_tracking_service.dart';
import 'package:cribs_arena/services/saved_property_service.dart';
import 'package:cribs_arena/utils/error_handler.dart';
import 'package:cribs_arena/utils/snackbar_helper.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/app_network_image.dart';
import 'package:cribs_arena/widgets/content_card.dart';
import 'package:cribs_arena/widgets/shimmer_box.dart';
import 'package:cribs_arena/widgets/state_views.dart';
import 'package:cribs_arena/widgets/status_badge.dart';
import 'package:cribs_arena/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flash/flash.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

class PropertyDetailsScreen extends StatefulWidget {
  final Property? property;
  final String? propertyId;
  final bool isOwner;
  final SavedPropertyService? savedPropertyService;
  final PropertyTrackingService? trackingService;

  const PropertyDetailsScreen({
    super.key,
    this.property,
    this.propertyId,
    this.isOwner = false,
    this.savedPropertyService,
    this.trackingService,
  }) : assert(property != null || propertyId != null,
            'Either property or propertyId must be provided');

  @override
  State<PropertyDetailsScreen> createState() => _PropertyDetailsScreenState();
}

class _PropertyDetailsScreenState extends State<PropertyDetailsScreen>
    with RouteAware {
  final PageController _pageController = PageController();
  final PropertyService _propertyService = PropertyService();
  late final SavedPropertyService _savedPropertyService;
  final AuthService _authService = AuthService();
  late final PropertyTrackingService _trackingService;

  Property? _property;
  bool _isLoading = false;
  String? _error;
  bool _isDescriptionExpanded = false;
  bool _isSaved = false;
  bool _hasTrackedView = false;

  @override
  void initState() {
    super.initState();
    _trackingService = widget.trackingService ?? PropertyTrackingService();
    _savedPropertyService =
        widget.savedPropertyService ?? SavedPropertyService();
    if (widget.property != null) {
      _property = widget.property;
      _checkSavedStatus(widget.property!);
      _trackPropertyView(widget.property!);

      // If property is passed but agent info is missing, fetch full details
      if (_property?.agent == null) {
        debugPrint(
            '⚠️ Property passed without agent info. Fetching full details using numeric ID...');
        _fetchPropertyById(_property!.id.toString());
      }
    } else if (widget.propertyId != null) {
      _fetchPropertyById(widget.propertyId!);
    }
  }

  @override
  void didUpdateWidget(covariant PropertyDetailsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.property != oldWidget.property && widget.property != null) {
      _property = widget.property;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) {
      app_main.routeObserver.subscribe(this, route);
    }
  }

  /// Track property view once per visit using the canonical public propertyId.
  Future<void> _trackPropertyView(Property property) async {
    if (_hasTrackedView) return;
    _hasTrackedView = true;

    final trackingId = property.propertyId.trim().isNotEmpty
        ? property.propertyId.trim()
        : property.id.toString();

    try {
      await _trackingService.incrementViewCount(trackingId);
      debugPrint('✅ Property view tracked for $trackingId');
    } catch (e) {
      // Allow retry only if tracking request failed unexpectedly.
      _hasTrackedView = false;
      debugPrint('⚠️ Failed to track property view: $e');
    }
  }

  /// Called when the top route has been popped off, and this route shows up.
  @override
  void didPopNext() {
    // Do not re-increment views when returning from full-screen photo preview.
  }

  @override
  void dispose() {
    // Unsubscribe from RouteObserver
    app_main.routeObserver.unsubscribe(this);
    _pageController.dispose();
    _propertyService.dispose();
    super.dispose();
  }

  Future<void> _fetchPropertyById(String id) async {
    if (!mounted) return;

    setState(() {
      _error = null;
      _isLoading = true;
    });

    try {
      final fetched = await _propertyService.getPropertyById(id);
      if (mounted) {
        setState(() {
          _property = fetched;
          _isLoading = false;
        });
        _checkSavedStatus(fetched);
        _trackPropertyView(fetched);
      }
    } on NetworkException catch (e) {
      String errorMessage = 'Failed to load property';
      if (e.isConnectionError) {
        errorMessage = 'No internet connection';
      } else if (e.type == NetworkErrorType.notFound) {
        errorMessage = 'Property not found';
      }
      if (mounted) {
        setState(() {
          _error = errorMessage;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = ErrorHandler.getErrorMessage(e);
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _checkSavedStatus(Property property) async {
    final isLoggedIn = await _authService.isLoggedIn();
    if (!isLoggedIn) {
      if (mounted) setState(() => _isSaved = false);
      return;
    }

    try {
      final saved = await _savedPropertyService
          .isPropertySaved(property.propertyId.toString());
      if (mounted) setState(() => _isSaved = saved);
    } catch (e) {
      debugPrint('Error checking saved status: $e');
      if (mounted) setState(() => _isSaved = false);
    }
  }

  Future<void> _toggleSavedStatus(Property property) async {
    final isLoggedIn = await _authService.isLoggedIn();
    if (!isLoggedIn) {
      if (mounted) _showLoginDialog();
      return;
    }

    final originalSavedStatus = _isSaved;
    setState(() => _isSaved = !_isSaved);

    try {
      if (originalSavedStatus) {
        // Unsaving property
        await _savedPropertyService
            .unsaveProperty(property.propertyId.toString());

        // Decrement leads count (fire and forget)
        _trackingService
            .decrementLeadsCount(
              property.propertyId.toString(),
            )
            .then((_) => debugPrint('✅ Leads count decremented'))
            .catchError((e) {
          debugPrint('⚠️ Failed to decrement leads count: $e');
        });

        if (mounted) {
          SnackbarHelper.showInfo(context, 'Property unsaved',
              position: FlashPosition.bottom);
        }
      } else {
        // Saving property
        await _savedPropertyService
            .saveProperty(property.propertyId.toString());

        // Increment leads count (fire and forget)
        _trackingService
            .incrementLeadsCount(
              property.propertyId.toString(),
            )
            .then((_) => debugPrint('✅ Leads count incremented'))
            .catchError((e) {
          debugPrint('⚠️ Failed to increment leads count: $e');
        });

        if (mounted) {
          SnackbarHelper.showInfo(context, 'Property saved',
              position: FlashPosition.bottom);
        }
      }
    } on NetworkException catch (e) {
      setState(() => _isSaved = originalSavedStatus);
      if (!mounted) return;
      String message = e.message;
      if (e.isAuthError) {
        message = 'Please log in again';
        _showLoginDialog();
      } else if (e.isConnectionError) {
        message = 'No internet connection';
      }
      SnackbarHelper.showError(context, message,
          position: FlashPosition.bottom);
    } catch (e) {
      setState(() => _isSaved = originalSavedStatus);
      if (!mounted) return;
      SnackbarHelper.showError(context, ErrorHandler.getErrorMessage(e),
          position: FlashPosition.bottom);
    }
  }

  Future<void> _startChatWithAgent(Property property) async {
    final agent = property.agent;
    if (agent == null) {
      SnackbarHelper.showError(context, 'Agent information not available',
          position: FlashPosition.bottom);
      return;
    }

    try {
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      final currentUser = userProvider.user;

      if (currentUser == null) {
        _showLoginDialog();
        return;
      }

      // Get user_id and validate
      final rawUserId = currentUser['user_id'];
      if (rawUserId == null) {
        debugPrint('❌ Error: user_id is null in currentUser');
        SnackbarHelper.showError(
            context, 'User ID not found. Please log in again.',
            position: FlashPosition.bottom);
        return;
      }

      final userId = 'user_$rawUserId'; // Add user_ prefix for MongoDB format
      final agentId = 'agent_${agent.agentId}';

      debugPrint('💬 Starting chat: userId=$userId, agentId=$agentId');

      final chatService = ChatService();

      final userAvatarUrl =
          ChatHelper.getFullImageUrl(currentUser['profile_picture_url']);
      final agentAvatarUrl = ChatHelper.getFullImageUrl(agent.profileImage);

      debugPrint('👤 User avatar URL: $userAvatarUrl');
      debugPrint('👨‍💼 Agent avatar URL: $agentAvatarUrl');

      final conversationId = await chatService.findOrCreateConversation(
        userId: userId,
        agentId: agentId,
        userName: currentUser['full_name'] ?? 'You',
        userAvatar: userAvatarUrl,
        agentName: agent.fullName,
        agentAvatar: agentAvatarUrl,
      );

      if (!mounted) return;

      debugPrint('✅ Conversation created: $conversationId');

      // Create prefilled message with property details
      final prefilledMessage =
          "Hi! I'm interested in ${property.title}. Can you provide more information?";

      // Prepare property data for the property card in chat
      final propertyImages = property.images
          .map((img) => AppFormatters.resolveStorageUrl(img))
          .where((u) => u.isNotEmpty)
          .toList();

      final propertyData = {
        'propertyId': property
            .propertyId, // Use propertyId string for consistency across apps
        'title': property.title,
        'type': property.type,
        'location': property.location,
        'price': property.price,
        'beds': property.beds,
        'baths': property.baths,
        'images': propertyImages,
        'listingType': property.listingType,
      };

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ConversationScreen(
            conversationId: conversationId,
            otherParticipantId: agentId,
            agentName: agent.fullName,
            agentImageUrl: agentAvatarUrl,
            initialMessage: prefilledMessage,
            initialPropertyData: propertyData, // Pass property data for card
          ),
        ),
      );
    } catch (e) {
      debugPrint('❌ Error starting chat: $e');
      if (!mounted) return;
      SnackbarHelper.showError(context, ErrorHandler.getErrorMessage(e),
          position: FlashPosition.bottom);
    }
  }

  void _showLoginDialog() {
    showDialog(
      context: context,
      builder: (context) => CustomAlertDialog(
        title: const Text('Login Required'),
        content: const Text('You need to be logged in to save properties.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const LoginScreen()),
              );
            },
            child: const Text('Login'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _property == null) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: SkeletonPropertyDetails(),
      );
    }

    if (_error != null && _property == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            const AppHeaderBar(title: 'Property Details'),
            Expanded(
              child: ErrorStateView(
                message: _error!,
                onRetry: () {
                  if (widget.propertyId != null) {
                    _fetchPropertyById(widget.propertyId!);
                  } else {
                    Navigator.pop(context);
                  }
                },
              ),
            ),
          ],
        ),
      );
    }

    if (_property == null) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: EmptyStateView(
          icon: Icons.home_work_outlined,
          title: 'Property not found',
          subtitle: 'This listing may have been removed.',
        ),
      );
    }

    final p = _property!;
    final propertyTitle = p.title.isNotEmpty ? p.title : 'Untitled property';
    final propertyImages = p.images.isNotEmpty
        ? p.images
        : ['assets/images/property_skeleton.jpg'];
    final propertyDescription = p.description.isNotEmpty
        ? p.description
        : 'No description available.';
    final propertyListingType =
        p.listingType.isNotEmpty ? p.listingType : 'Available';

    final agentName =
        '${p.agent?.firstName ?? ''} ${p.agent?.lastName ?? ''}'.trim();
    final listedByText = agentName.isNotEmpty
        ? 'Listed by $agentName'
        : 'Listed on Cribs Arena';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          AppHeaderBar(
            title: 'Property Details',
            subtitle: '$listedByText • ${_getTimeAgo(p.createdAt)}',
            actions: [
              IconButton(
                onPressed: () => _startChatWithAgent(p),
                tooltip: 'Message Agent',
                icon: const Icon(
                  FeatherIcons.messageCircle,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              IconButton(
                onPressed: () => _toggleSavedStatus(p),
                tooltip: _isSaved ? 'Unsave' : 'Save',
                icon: Icon(
                  _isSaved ? Icons.bookmark_rounded : FeatherIcons.bookmark,
                  color: _isSaved ? AppColors.primary : AppColors.textSecondary,
                  size: _isSaved ? 22 : 20,
                ),
              ),
            ],
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppDimens.screenPaddingH,
                14,
                AppDimens.screenPaddingH,
                20,
              ),
              children: [
                _buildImageSlider(propertyImages, propertyListingType),
                if (propertyImages.length > 1) ...[
                  const SizedBox(height: 10),
                  _buildPageIndicator(propertyImages.length),
                ],
                const SizedBox(height: 14),
                _buildOverviewCard(p, propertyTitle),
                const SizedBox(height: 14),
                _buildDescriptionCard(propertyDescription),
                if (p.amenities.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _buildAmenitiesCard(p),
                ],
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomButtons(p),
    );
  }

  String _getTimeAgo(DateTime? createdAt) {
    if (createdAt == null) return 'Recently';
    final diff = DateTime.now().difference(createdAt);
    if (diff.inDays > 365) {
      final years = (diff.inDays / 365).floor();
      return '${years}y ago';
    } else if (diff.inDays > 0) {
      return '${diff.inDays}d ago';
    } else if (diff.inHours > 0) {
      return '${diff.inHours}h ago';
    } else if (diff.inMinutes > 0) {
      return '${diff.inMinutes}m ago';
    }
    return 'Just now';
  }

  bool _isPlaceholderImage(String path) {
    final trimmed = path.trim();
    if (trimmed.isEmpty) return true;
    if (trimmed.startsWith('assets/') ||
        trimmed.contains('property_skeleton')) {
      return true;
    }
    final resolved = AppFormatters.resolveStorageUrl(trimmed);
    return !resolved.startsWith('http');
  }

  Widget _buildImageSlider(List<String> images, String listingType) {
    final viewableUrls = images
        .where((img) => !_isPlaceholderImage(img))
        .map((img) => AppFormatters.resolveStorageUrl(img))
        .toList();

    return Builder(
      builder: (context) => SizedBox(
        height: AppDimens.mediaHeight(
          context,
          fraction: 0.28,
          minHeight: 200,
          maxHeight: 320,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppDimens.radius),
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(
                color: AppColors.border,
                width: AppDimens.borderWidth,
              ),
            ),
            child: PageView.builder(
              controller: _pageController,
              itemCount: images.length,
              itemBuilder: (context, index) {
                final rawImg = images[index];
                final isPlaceholder =
                    viewableUrls.isEmpty || _isPlaceholderImage(rawImg);

                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (isPlaceholder) {
                      SnackbarHelper.showInfo(
                        context,
                        'No property image available for full-screen view.',
                        position: FlashPosition.bottom,
                      );
                      return;
                    }
                    final resolved = AppFormatters.resolveStorageUrl(rawImg);
                    final targetIdx = viewableUrls.indexOf(resolved);
                    AppNavigator.push(
                      context,
                      FullScreenImageViewer(
                        images: viewableUrls,
                        initialIndex: targetIdx >= 0 ? targetIdx : 0,
                        propertyTitle: _property?.title,
                      ),
                    );
                  },
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AppNetworkImage(imagePath: rawImg),
                      if (widget.isOwner)
                        const Positioned(
                          top: 12,
                          left: 12,
                          child: StatusBadge(
                            text: kOwnerText,
                            icon: Icons.person_outline_rounded,
                            backgroundColor: Colors.black54,
                            color: AppColors.textInverse,
                          ),
                        ),
                      Positioned(
                        top: 12,
                        right: 12,
                        child: StatusBadge(
                          text: listingType,
                          backgroundColor: Colors.black54,
                          color: AppColors.textInverse,
                        ),
                      ),
                      if (!isPlaceholder)
                        Positioned(
                          bottom: 10,
                          right: 10,
                          child: Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.52),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              FeatherIcons.maximize2,
                              size: 14,
                              color: AppColors.textInverse,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPageIndicator(int count) {
    return Center(
      child: SmoothPageIndicator(
        controller: _pageController,
        count: count,
        effect: const WormEffect(
          dotHeight: 7,
          dotWidth: 7,
          activeDotColor: AppColors.primary,
          dotColor: AppColors.borderMedium,
        ),
      ),
    );
  }

  Widget _buildOverviewCard(Property p, String title) {
    final priceLabel = p.price > 0
        ? AppFormatters.formatNaira(p.price)
        : 'Price on request';
    final address =
        p.address?.isNotEmpty == true ? p.address! : p.location;

    return ContentCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            priceLabel,
            style: AppTextStyles.h1.copyWith(
              fontSize: 22,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(title, style: AppTextStyles.h2.copyWith(fontSize: 17)),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 16,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  address,
                  style: AppTextStyles.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 0.5, thickness: 0.5),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              _SpecPill(
                icon: Icons.king_bed_outlined,
                label: '${p.beds} Beds',
              ),
              _SpecPill(
                icon: Icons.bathtub_outlined,
                label: '${p.baths} Baths',
              ),
              if (p.sqft > 0)
                _SpecPill(
                  icon: Icons.square_foot_outlined,
                  label: '${p.sqft} sqft',
                ),
              if (p.type.isNotEmpty)
                _SpecPill(
                  icon: Icons.home_work_outlined,
                  label: p.type,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDescriptionCard(String description) {
    return ContentCard(
      title: kPropertyDescriptionTitleText,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            description,
            style: AppTextStyles.bodyLarge.copyWith(
              color: AppColors.textSecondary,
              height: 1.55,
            ),
            maxLines: _isDescriptionExpanded ? null : 4,
            overflow: _isDescriptionExpanded
                ? TextOverflow.visible
                : TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => setState(
              () => _isDescriptionExpanded = !_isDescriptionExpanded,
            ),
            child: Text(
              _isDescriptionExpanded ? 'Read less' : kReadMoreText,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAmenitiesCard(Property p) {
    return ContentCard(
      title: 'Amenities',
      padding: const EdgeInsets.all(14),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: p.amenities.map((amenity) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(AppDimens.radiusPill),
            ),
            child: Text(
              amenity,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildBottomButtons(Property p) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(
            color: AppColors.border,
            width: AppDimens.borderWidth,
          ),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimens.screenPaddingH,
            10,
            AppDimens.screenPaddingH,
            10,
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    final agent = p.agent;
                    final agentId = p.agentId?.toString();
                    if (agent == null || agentId == null || agentId.isEmpty) {
                      SnackbarHelper.showError(
                        context,
                        'Agent information not available.',
                        position: FlashPosition.bottom,
                      );
                      return;
                    }
                    AppNavigator.push(
                      context,
                      PropertyListScreen(
                        agentId: agentId,
                        agentName: agent.fullName,
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(
                      color: AppColors.primary,
                      width: 1.0,
                    ),
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                    ),
                  ),
                  child: const Text(
                    'Agent Listings',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: () async {
                    final loggedIn = await _authService.isLoggedIn();
                    if (!loggedIn) {
                      _showLoginDialog();
                      return;
                    }
                    if (!mounted) return;
                    if (p.agent != null) {
                      AppNavigator.push(
                        context,
                        BookingScreen(agent: p.agent!, propertyDbId: p.id),
                      );
                    } else {
                      SnackbarHelper.showError(
                        context,
                        'Agent information not available.',
                        position: FlashPosition.bottom,
                      );
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.textInverse,
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                    ),
                  ),
                  icon: const Icon(Icons.event_available_outlined, size: 18),
                  label: const Text(
                    kBookInspectionText,
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpecPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _SpecPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
          Icon(icon, size: 14, color: AppColors.primary),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }
}
