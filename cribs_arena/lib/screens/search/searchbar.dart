import 'package:flutter/material.dart';
import 'package:cribs_arena/screens/search/search_screen.dart';
import 'package:cribs_arena/screens/search/filter_bottom_sheet.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimens.dart';
import '../../core/constants/app_text_styles.dart';

class SearchBarWidget extends StatelessWidget {
  final String hintText;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final IconData? icon;
  final bool enableNavigation;
  final bool showFilterIcon;
  final VoidCallback? onFilterTap;

  const SearchBarWidget({
    super.key,
    required this.hintText,
    this.controller,
    this.onChanged,
    this.onSubmitted,
    this.icon,
    this.enableNavigation = true,
    this.showFilterIcon = false,
    this.onFilterTap,
  });

  @override
  Widget build(BuildContext context) {
    final shouldNavigate = controller == null && enableNavigation;

    return GestureDetector(
      onTap: shouldNavigate
          ? () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SearchScreen()),
              );
            }
          : null,
      child: Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 14),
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
            Icon(
              icon ?? Icons.search_rounded,
              color: AppColors.primary,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: shouldNavigate
                  ? Text(
                      hintText,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    )
                  : TextField(
                      controller: controller,
                      onChanged: onChanged,
                      onSubmitted: onSubmitted,
                      style: AppTextStyles.bodyLarge,
                      decoration: InputDecoration(
                        hintText: hintText,
                        hintStyle: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textMuted,
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
            ),
            if (showFilterIcon)
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: onFilterTap ??
                    () async {
                      final filters =
                          await showModalBottomSheet<Map<String, dynamic>>(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (_) => const FilterBottomSheet(),
                      );
                      if (filters != null && context.mounted) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                SearchScreen(initialFilters: filters),
                          ),
                        );
                      }
                    },
                child: const Padding(
                  padding: EdgeInsets.all(6),
                  child: Icon(
                    Icons.tune_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
