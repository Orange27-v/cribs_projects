import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimens.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../screens/chat/location_picker_screen.dart';

/// Clean modern chat composer bar modeled after Sendalli's flat input spec.
class ChatInputBar extends StatefulWidget {
  final ValueChanged<String> onSendMessage;
  final ValueChanged<LatLng> onSendLocation;
  final String recipientName;
  final String? initialMessage;

  const ChatInputBar({
    super.key,
    required this.onSendMessage,
    required this.onSendLocation,
    required this.recipientName,
    this.initialMessage,
  });

  @override
  State<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends State<ChatInputBar> {
  final TextEditingController _controller = TextEditingController();
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialMessage != null && widget.initialMessage!.isNotEmpty) {
      _controller.text = widget.initialMessage!;
      _hasText = true;
    }
    _controller.addListener(() {
      final nonEmpty = _controller.text.trim().isNotEmpty;
      if (nonEmpty != _hasText && mounted) {
        setState(() => _hasText = nonEmpty);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    widget.onSendMessage(text);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.border, width: AppDimens.borderWidth),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        12,
        10,
        12,
        MediaQuery.of(context).padding.bottom + 10,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Material(
            color: AppColors.primaryLight,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () async {
                final LatLng? picked = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const LocationPickerScreen(),
                  ),
                );
                if (picked != null) {
                  widget.onSendLocation(picked);
                }
              },
              child: const Padding(
                padding: EdgeInsets.all(10),
                child: Icon(
                  FeatherIcons.mapPin,
                  color: AppColors.primary,
                  size: 19,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: AppColors.border,
                  width: AppDimens.borderWidth,
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: TextField(
                controller: _controller,
                minLines: 1,
                maxLines: 5,
                style: AppTextStyles.bodyLarge.copyWith(fontSize: 14),
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  hintText: 'Message ${widget.recipientName}...',
                  hintStyle: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textMuted,
                    fontSize: 14,
                  ),
                  isDense: true,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            decoration: BoxDecoration(
              color: _hasText ? AppColors.primary : AppColors.borderMedium,
              shape: BoxShape.circle,
            ),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _hasText ? _submit : null,
              child: const Padding(
                padding: EdgeInsets.all(10),
                child: Icon(
                  FeatherIcons.send,
                  color: AppColors.textInverse,
                  size: 20,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
