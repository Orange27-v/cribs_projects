import 'dart:async';

import 'package:cribs_arena/screens/search/filter_bottom_sheet.dart';
import 'package:cribs_arena/screens/search/search_screen.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimens.dart';
import '../../core/constants/app_text_styles.dart';

/// Clean search field supporting either read-only navigation to [SearchScreen]
/// or inline debounced input with focus highlight, clear action, and filter access.
class SearchBarWidget extends StatefulWidget {
  final String hintText;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onDebouncedChanged;
  final Duration debounceDuration;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;
  final IconData? icon;
  final bool enableNavigation;
  final bool showFilterIcon;
  final VoidCallback? onFilterTap;
  final bool hasActiveFilters;
  final int activeFilterCount;
  final bool autofocus;

  const SearchBarWidget({
    super.key,
    required this.hintText,
    this.controller,
    this.focusNode,
    this.onChanged,
    this.onDebouncedChanged,
    this.debounceDuration = const Duration(milliseconds: 350),
    this.onSubmitted,
    this.onClear,
    this.icon,
    this.enableNavigation = true,
    this.showFilterIcon = false,
    this.onFilterTap,
    this.hasActiveFilters = false,
    this.activeFilterCount = 0,
    this.autofocus = false,
  });

  @override
  State<SearchBarWidget> createState() => _SearchBarWidgetState();
}

class _SearchBarWidgetState extends State<SearchBarWidget> {
  FocusNode? _ownedFocusNode;
  Timer? _debounceTimer;
  String _lastDebouncedQuery = '';
  bool _isFocused = false;
  bool _hasText = false;

  FocusNode get _effectiveFocusNode =>
      widget.focusNode ?? (_ownedFocusNode ??= FocusNode());

  bool get _isNavigationOnly =>
      widget.controller == null && widget.enableNavigation && !widget.autofocus;

  @override
  void initState() {
    super.initState();
    _hasText = widget.controller?.text.isNotEmpty ?? false;
    _lastDebouncedQuery = widget.controller?.text.trim() ?? '';
    _effectiveFocusNode.addListener(_handleFocusChange);
    widget.controller?.addListener(_handleControllerChange);
  }

  @override
  void didUpdateWidget(covariant SearchBarWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownedFocusNode)
          ?.removeListener(_handleFocusChange);
      _effectiveFocusNode.addListener(_handleFocusChange);
    }
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_handleControllerChange);
      widget.controller?.addListener(_handleControllerChange);
      _hasText = widget.controller?.text.isNotEmpty ?? false;
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    (widget.focusNode ?? _ownedFocusNode)?.removeListener(_handleFocusChange);
    _ownedFocusNode?.dispose();
    widget.controller?.removeListener(_handleControllerChange);
    super.dispose();
  }

  void _handleFocusChange() {
    if (!mounted) return;
    final focused = _effectiveFocusNode.hasFocus;
    if (focused != _isFocused) {
      setState(() => _isFocused = focused);
    }
  }

  void _handleControllerChange() {
    if (!mounted) return;
    final nonEmpty = widget.controller?.text.isNotEmpty ?? false;
    if (nonEmpty != _hasText) {
      setState(() => _hasText = nonEmpty);
    }
  }

  void _onTextChanged(String value) {
    if (!mounted) return;
    final nonEmpty = value.isNotEmpty;
    if (nonEmpty != _hasText) {
      setState(() => _hasText = nonEmpty);
    }
    widget.onChanged?.call(value);

    if (widget.onDebouncedChanged == null) return;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(widget.debounceDuration, () {
      if (!mounted) return;
      final trimmed = value.trim();
      if (trimmed == _lastDebouncedQuery) return;
      _lastDebouncedQuery = trimmed;
      widget.onDebouncedChanged?.call(trimmed);
    });
  }

  void _clearInput() {
    _debounceTimer?.cancel();
    _lastDebouncedQuery = '';
    widget.controller?.clear();
    setState(() => _hasText = false);
    widget.onChanged?.call('');
    widget.onDebouncedChanged?.call('');
    widget.onClear?.call();
  }

  Future<void> _defaultFilterTap() async {
    final filters = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const FilterBottomSheet(),
    );
    if (filters != null && mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SearchScreen(initialFilters: filters),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = _isFocused ? AppColors.primary : AppColors.border;

    return GestureDetector(
      onTap: _isNavigationOnly
          ? () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SearchScreen()),
              );
            }
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        constraints: const BoxConstraints(minHeight: 46),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        decoration: BoxDecoration(
          color: _isFocused ? AppColors.surface : AppColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(AppDimens.radius),
          border: Border.all(
            color: borderColor,
            width: _isFocused ? 1.2 : AppDimens.borderWidth,
          ),
        ),
        child: Row(
          children: [
            Icon(
              widget.icon ?? FeatherIcons.search,
              color: _isFocused ? AppColors.primary : AppColors.primaryDark,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _isNavigationOnly
                  ? Text(
                      widget.hintText,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    )
                  : TextField(
                      controller: widget.controller,
                      focusNode: _effectiveFocusNode,
                      autofocus: widget.autofocus,
                      textInputAction: TextInputAction.search,
                      onChanged: _onTextChanged,
                      onSubmitted: (value) {
                        _debounceTimer?.cancel();
                        _lastDebouncedQuery = value.trim();
                        widget.onSubmitted?.call(value);
                      },
                      style: AppTextStyles.bodyLarge,
                      decoration: InputDecoration(
                        hintText: widget.hintText,
                        hintStyle: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textMuted,
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        isDense: true,
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
            ),
            if (!_isNavigationOnly && _hasText)
              IconButton(
                tooltip: 'Clear search',
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: EdgeInsets.zero,
                icon: const Icon(
                  FeatherIcons.x,
                  color: AppColors.textMuted,
                  size: 17,
                ),
                onPressed: _clearInput,
              ),
            if (widget.showFilterIcon) ...[
              Container(
                width: 0.7,
                height: 20,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                color: AppColors.border,
              ),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: widget.onFilterTap ?? _defaultFilterTap,
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: widget.hasActiveFilters
                      ? BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(8),
                        )
                      : null,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(
                        FeatherIcons.sliders,
                        color: AppColors.primary,
                        size: 18,
                      ),
                      if (widget.hasActiveFilters)
                        Positioned(
                          top: -4,
                          right: -5,
                          child: Container(
                            padding: widget.activeFilterCount > 0
                                ? const EdgeInsets.symmetric(
                                    horizontal: 4, vertical: 1)
                                : null,
                            constraints: const BoxConstraints(
                              minWidth: 8,
                              minHeight: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: widget.activeFilterCount > 0
                                ? Text(
                                    '${widget.activeFilterCount}',
                                    style: AppTextStyles.caption.copyWith(
                                      color: AppColors.textInverse,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  )
                                : null,
                          ),
                        ),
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
}
