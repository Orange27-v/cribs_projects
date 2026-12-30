import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/widgets/settings_kit.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AddTagBottomSheet extends StatefulWidget {
  final String chatIdentifier;
  final List<String> currentTags;

  const AddTagBottomSheet({
    super.key,
    required this.chatIdentifier,
    this.currentTags = const [],
  });

  @override
  State<AddTagBottomSheet> createState() => _AddTagBottomSheetState();
}

class _AddTagBottomSheetState extends State<AddTagBottomSheet> {
  final TextEditingController _tagController = TextEditingController();
  List<String> _allTags = [];
  List<String> _userTags = [];

  static const List<String> _defaultTags = [
    'Priority',
    'Follow Up',
    'Inspection',
    'Shortlist',
  ];

  @override
  void initState() {
    super.initState();
    _userTags = List.from(widget.currentTags);
    _loadTags();
  }

  @override
  void dispose() {
    _tagController.dispose();
    super.dispose();
  }

  Future<void> _loadTags() async {
    final prefs = await SharedPreferences.getInstance();
    final storedAll = prefs.getStringList('all_tags') ?? [];
    final savedUserTags =
        prefs.getStringList('user_tags_${widget.chatIdentifier}') ?? [];
    if (!mounted) return;
    setState(() {
      _userTags = {..._userTags, ...savedUserTags}.toList();
      _allTags = {..._defaultTags, ...storedAll, ..._userTags}.toList();
    });
  }

  Future<void> _addTag() async {
    final newTag = _tagController.text.trim();
    if (newTag.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    if (!_allTags.contains(newTag)) {
      _allTags = [..._allTags, newTag];
      await prefs.setStringList('all_tags', _allTags);
    }
    if (!_userTags.contains(newTag)) {
      _userTags = [..._userTags, newTag];
      await prefs.setStringList('user_tags_${widget.chatIdentifier}', _userTags);
    }

    _tagController.clear();
    if (mounted) setState(() {});
  }

  Future<void> _toggleTag(String tag) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      if (_userTags.contains(tag)) {
        _userTags.remove(tag);
      } else {
        _userTags.add(tag);
      }
    });
    await prefs.setStringList('user_tags_${widget.chatIdentifier}', _userTags);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderMedium,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const IconTile(
                icon: FeatherIcons.tag,
                tone: AppColors.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Conversation Tags', style: AppTextStyles.h3),
                    Text(
                      'Organize this chat for faster filtering',
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => Navigator.of(context).pop(true),
                icon: const Icon(
                  FeatherIcons.x,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _tagController,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _addTag(),
                  style: AppTextStyles.bodyLarge,
                  decoration: const InputDecoration(
                    hintText: 'Create custom tag...',
                    prefixIcon: Icon(FeatherIcons.hash, size: 17),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _addTag,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(88, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  icon: const Icon(FeatherIcons.plus, size: 16),
                  label: const Text('Add'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_allTags.isNotEmpty)
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 210),
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _allTags.map((tag) {
                    final isSelected = _userTags.contains(tag);
                    return InkWell(
                      onTap: () => _toggleTag(tag),
                      borderRadius:
                          BorderRadius.circular(AppDimens.radiusPill),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primaryLight
                              : AppColors.surfaceSubtle,
                          borderRadius:
                              BorderRadius.circular(AppDimens.radiusPill),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.border,
                            width: AppDimens.borderWidth,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isSelected
                                  ? FeatherIcons.check
                                  : FeatherIcons.tag,
                              size: 13,
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.textMuted,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              tag,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.textPrimary,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              _userTags.isEmpty
                  ? 'Done'
                  : 'Save Tags (${_userTags.length})',
            ),
          ),
        ],
      ),
    );
  }
}
