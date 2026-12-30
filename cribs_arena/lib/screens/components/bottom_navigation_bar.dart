import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimens.dart';
import '../../core/constants/app_text_styles.dart';
import '../../provider/user_provider.dart';
import '../../services/chat_service.dart';
import '../../widgets/widgets.dart';

class CustomBottomNavigationBar extends StatefulWidget {
  final int currentIndex;
  final Function(int) onTap;

  const CustomBottomNavigationBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  State<CustomBottomNavigationBar> createState() =>
      _CustomBottomNavigationBarState();
}

class _CustomBottomNavigationBarState extends State<CustomBottomNavigationBar> {
  String? _trackedUserId;
  Stream<int>? _unreadStream;

  Stream<int> _streamForUser(String? rawUserId) {
    if (rawUserId == null || rawUserId.isEmpty) {
      return Stream<int>.value(0);
    }
    final fullId = 'user_$rawUserId';
    if (_trackedUserId != fullId || _unreadStream == null) {
      _trackedUserId = fullId;
      _unreadStream = ChatService().getUnreadCountStream(fullId);
    }
    return _unreadStream!;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<UserProvider>(
      builder: (context, userProvider, child) {
        final profilePicturePath =
            userProvider.user?['profile_picture_url']?.toString();
        final rawUserId = userProvider.user?['user_id']?.toString();
        final ImageProvider profileImage =
            getResolvedImageProvider(profilePicturePath);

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
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: _NavItem(
                      label: 'Discover',
                      selected: widget.currentIndex == 0,
                      onTap: () => widget.onTap(0),
                      icon: Icon(
                        FeatherIcons.compass,
                        size: 21,
                        color: widget.currentIndex == 0
                            ? AppColors.primary
                            : AppColors.textMuted,
                      ),
                    ),
                  ),
                  Expanded(
                    child: _NavItem(
                      label: 'Saved',
                      selected: widget.currentIndex == 1,
                      onTap: () => widget.onTap(1),
                      icon: Icon(
                        FeatherIcons.bookmark,
                        size: 21,
                        color: widget.currentIndex == 1
                            ? AppColors.primary
                            : AppColors.textMuted,
                      ),
                    ),
                  ),
                  Expanded(
                    child: _NavItem(
                      label: 'Chat',
                      selected: widget.currentIndex == 2,
                      onTap: () => widget.onTap(2),
                      icon: StreamBuilder<int>(
                        stream: _streamForUser(rawUserId),
                        initialData: 0,
                        builder: (context, snapshot) {
                          final unreadCount = snapshot.data ?? 0;
                          return Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Icon(
                                FeatherIcons.messageCircle,
                                size: 21,
                                color: widget.currentIndex == 2
                                    ? AppColors.primary
                                    : AppColors.textMuted,
                              ),
                              if (unreadCount > 0)
                                Positioned(
                                  right: -7,
                                  top: -6,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4.5,
                                      vertical: 1.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.success,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: AppColors.surface,
                                        width: 1.5,
                                      ),
                                    ),
                                    constraints: const BoxConstraints(
                                      minWidth: 16,
                                      minHeight: 16,
                                    ),
                                    child: Text(
                                      unreadCount > 99 ? '99+' : '$unreadCount',
                                      style: const TextStyle(
                                        color: AppColors.textInverse,
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                  Expanded(
                    child: _NavItem(
                      label: 'Profile',
                      selected: widget.currentIndex == 3,
                      onTap: () => widget.onTap(3),
                      icon: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          image: DecorationImage(
                            image: profileImage,
                            fit: BoxFit.cover,
                          ),
                          border: Border.all(
                            color: widget.currentIndex == 3
                                ? AppColors.primary
                                : AppColors.border,
                            width: widget.currentIndex == 3 ? 2 : 0.5,
                          ),
                        ),
                      ),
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

class _NavItem extends StatelessWidget {
  final Widget icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          const SizedBox(height: 3),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              fontSize: 11,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? AppColors.primary : AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
