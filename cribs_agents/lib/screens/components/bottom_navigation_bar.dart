import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/provider/agent_provider.dart';
import 'package:cribs_agents/services/chat_service.dart';
import 'package:cribs_agents/widgets/app_network_image.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Clean flat Sendalli-styled bottom navigation bar using [FeatherIcons].
class CustomBottomNavigationBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const CustomBottomNavigationBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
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
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: _buildNavItem(
                  icon: Icon(
                    FeatherIcons.map,
                    size: 21,
                    color: currentIndex == 0
                        ? AppColors.primary
                        : AppColors.textMuted,
                  ),
                  label: 'Home',
                  index: 0,
                ),
              ),
              Expanded(
                child: _buildNavItem(
                  icon: Icon(
                    FeatherIcons.users,
                    size: 21,
                    color: currentIndex == 1
                        ? AppColors.primary
                        : AppColors.textMuted,
                  ),
                  label: 'Leads',
                  index: 1,
                ),
              ),
              Expanded(
                child: _buildNavItem(
                  icon: Icon(
                    FeatherIcons.home,
                    size: 21,
                    color: currentIndex == 2
                        ? AppColors.primary
                        : AppColors.textMuted,
                  ),
                  label: 'Properties',
                  index: 2,
                ),
              ),
              Expanded(
                child: _buildNavItem(
                  icon: Consumer<AgentProvider>(
                    builder: (context, agentProvider, _) {
                      final agentId = agentProvider.agent?.agentId;
                      return StreamBuilder<int>(
                        stream: agentId != null
                            ? ChatService()
                                .getUnreadCountStream('agent_$agentId')
                            : Stream.value(0),
                        initialData: 0,
                        builder: (context, snapshot) {
                          final unreadCount = snapshot.data ?? 0;
                          return _buildIconWithBadge(
                            icon: Icon(
                              FeatherIcons.messageCircle,
                              size: 20,
                              color: currentIndex == 3
                                  ? AppColors.primary
                                  : AppColors.textMuted,
                            ),
                            badgeCount: unreadCount,
                          );
                        },
                      );
                    },
                  ),
                  label: 'Messages',
                  index: 3,
                ),
              ),
              Expanded(
                child: _buildNavItem(
                  icon: Consumer<AgentProvider>(
                    builder: (context, agentProvider, _) {
                      final profileImageUrl =
                          agentProvider.agent?.profilePictureUrl;
                      return Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: currentIndex == 4
                                ? AppColors.primary
                                : AppColors.border,
                            width: currentIndex == 4 ? 2.0 : 0.5,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: AppNetworkImage.avatar(
                          imagePath: profileImageUrl,
                          width: 26,
                          height: 26,
                        ),
                      );
                    },
                  ),
                  label: 'Profile',
                  index: 4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIconWithBadge({
    required Widget icon,
    required int badgeCount,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        icon,
        if (badgeCount > 0)
          Positioned(
            right: -7,
            top: -5,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: AppColors.success,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.surface, width: 1.5),
              ),
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              child: Text(
                badgeCount > 99 ? '99+' : '$badgeCount',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textInverse,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w700,
                  height: 1.0,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildNavItem({
    required Widget icon,
    required String label,
    required int index,
  }) {
    final isSelected = currentIndex == index;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onTap(index),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.caption.copyWith(
              fontSize: 10.5,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? AppColors.primary : AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
