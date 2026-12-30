import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimens.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../models/agent.dart';
import '../../services/property_service.dart';
import '../status_badge.dart';

/// Compact flat hairline card displayed at the bottom of the discovery map
/// when an agent marker is selected.
class MapAgentPreviewCard extends StatefulWidget {
  final Agent agent;
  final VoidCallback onClose;
  final VoidCallback onViewProfile;
  final VoidCallback? onChat;
  final PropertyService? propertyService;

  const MapAgentPreviewCard({
    super.key,
    required this.agent,
    required this.onClose,
    required this.onViewProfile,
    this.onChat,
    this.propertyService,
  });

  @override
  State<MapAgentPreviewCard> createState() => _MapAgentPreviewCardState();
}

class _MapAgentPreviewCardState extends State<MapAgentPreviewCard> {
  static final Map<String, int> _countCache = {};

  int? _resolvedCount;
  bool _isLoadingCount = false;

  @override
  void initState() {
    super.initState();
    _syncOrFetchPropertyCount();
  }

  @override
  void didUpdateWidget(covariant MapAgentPreviewCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.agent.agentId != widget.agent.agentId ||
        oldWidget.agent.propertiesCount != widget.agent.propertiesCount) {
      _syncOrFetchPropertyCount();
    }
  }

  Future<void> _syncOrFetchPropertyCount() async {
    final directCount = widget.agent.propertiesCount;
    final agentId = widget.agent.agentId.trim();

    if (directCount != null) {
      if (agentId.isNotEmpty) {
        _countCache[agentId] = directCount;
      }
      if (mounted) {
        setState(() {
          _resolvedCount = directCount;
          _isLoadingCount = false;
        });
      }
      return;
    }

    if (agentId.isEmpty) {
      if (mounted) {
        setState(() {
          _resolvedCount = 0;
          _isLoadingCount = false;
        });
      }
      return;
    }

    if (_countCache.containsKey(agentId)) {
      if (mounted) {
        setState(() {
          _resolvedCount = _countCache[agentId];
          _isLoadingCount = false;
        });
      }
      return;
    }

    setState(() {
      _resolvedCount = null;
      _isLoadingCount = true;
    });

    try {
      final service = widget.propertyService ?? PropertyService();
      final response = await service.getPropertiesByAgentIdPaginated(
        agentId,
        page: 1,
        perPage: 1,
      );
      _countCache[agentId] = response.total;
      if (!mounted || widget.agent.agentId.trim() != agentId) return;
      setState(() {
        _resolvedCount = response.total;
        _isLoadingCount = false;
      });
    } catch (_) {
      if (!mounted || widget.agent.agentId.trim() != agentId) return;
      setState(() {
        _resolvedCount = null;
        _isLoadingCount = false;
      });
    }
  }

  StatusBadge _buildPropertiesBadge() {
    if (_isLoadingCount && _resolvedCount == null) {
      return const StatusBadge(
        icon: FeatherIcons.home,
        text: 'Checking listings...',
        color: AppColors.textSecondary,
        backgroundColor: AppColors.surfaceSubtle,
      );
    }

    final count = _resolvedCount ?? 0;
    if (count > 0) {
      return StatusBadge(
        icon: FeatherIcons.home,
        text: '$count ${count == 1 ? 'property' : 'properties'} listed',
        color: AppColors.primaryDark,
        backgroundColor: AppColors.primaryLight,
      );
    }

    return const StatusBadge(
      icon: FeatherIcons.home,
      text: 'No properties listed',
      color: AppColors.textSecondary,
      backgroundColor: AppColors.surfaceSubtle,
    );
  }

  @override
  Widget build(BuildContext context) {
    final agent = widget.agent;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalMargin = (screenWidth * 0.036).clamp(10.0, 18.0);
    final cardPad = (screenWidth * 0.04).clamp(12.0, AppDimens.cardPadding);
    final photoUrl = AppFormatters.resolveStorageUrl(agent.profilePictureUrl);
    final rating = agent.averageRating ?? 0.0;
    final reviews = agent.totalReviews ?? 0;

    final badges = <Widget>[
      _buildPropertiesBadge(),
      if (agent.experienceYears != null && agent.experienceYears! > 0)
        StatusBadge(
          text: '${agent.experienceYears} yrs exp',
          color: AppColors.textSecondary,
          backgroundColor: AppColors.surfaceSubtle,
        ),
      if (agent.bookingFees != null && agent.bookingFees! > 0)
        StatusBadge(
          text: 'Fee ${AppFormatters.formatCompactNaira(agent.bookingFees!)}',
          color: AppColors.textSecondary,
          backgroundColor: AppColors.surfaceSubtle,
        ),
    ];

    return Container(
      margin: EdgeInsets.fromLTRB(horizontalMargin, 0, horizontalMargin, 14),
      padding: EdgeInsets.all(cardPad),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
        border: Border.all(
          color: AppColors.border,
          width: AppDimens.borderWidthMedium,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.primaryLight,
                backgroundImage:
                    photoUrl.startsWith('http') ? NetworkImage(photoUrl) : null,
                child: !photoUrl.startsWith('http')
                    ? Text(
                        agent.fullName.isNotEmpty
                            ? agent.fullName[0].toUpperCase()
                            : 'A',
                        style: AppTextStyles.h3
                            .copyWith(color: AppColors.primaryDark),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            agent.fullName.isNotEmpty
                                ? agent.fullName
                                : 'Verified Agent',
                            style: AppTextStyles.h3.copyWith(fontSize: 16),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (agent.isLicensed == true) ...[
                          const SizedBox(width: 6),
                          const Icon(
                            FeatherIcons.checkCircle,
                            size: 15,
                            color: AppColors.primary,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        if (rating > 0) ...[
                          const Icon(FeatherIcons.star,
                              size: 13, color: AppColors.warning),
                          const SizedBox(width: 3),
                          Text(
                            '${rating.toStringAsFixed(1)} ($reviews)',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        if ((agent.area ?? '').isNotEmpty)
                          Expanded(
                            child: Text(
                              agent.area!,
                              style: AppTextStyles.bodySmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: widget.onClose,
                icon: const Icon(FeatherIcons.x,
                    size: 19, color: AppColors.textMuted),
                visualDensity: VisualDensity.compact,
                tooltip: 'Dismiss',
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: badges,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (widget.onChat != null) ...[
                Expanded(
                  child: OutlinedButton(
                    onPressed: widget.onChat,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    child: const Text('Chat'),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                flex: widget.onChat != null ? 2 : 1,
                child: ElevatedButton(
                  onPressed: widget.onViewProfile,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: const Text(
                    'View Profile',
                    style: TextStyle(color: AppColors.textInverse),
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
