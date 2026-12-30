import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimens.dart';
import '../../../core/constants/app_text_styles.dart';
import '../models/chat_models.dart';

/// Centered day pill separator between message groups.
class DateSeparator extends StatelessWidget {
  final String label;

  const DateSeparator({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppDimens.radiusPill),
            border: Border.all(
              color: AppColors.border,
              width: AppDimens.borderWidth,
            ),
          ),
          child: Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// Clean flat message bubble with hairline border for received messages,
/// clickable URL parsing, inline timestamp, and delivery indicator.
class TextMessageBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isUser;

  const TextMessageBubble({
    super.key,
    required this.message,
    required this.isUser,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.76,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isUser ? AppColors.primary : AppColors.surface,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(isUser ? 16 : 4),
              bottomRight: Radius.circular(isUser ? 4 : 16),
            ),
            border: isUser
                ? null
                : Border.all(
                    color: AppColors.border,
                    width: AppDimens.borderWidth,
                  ),
          ),
          child: RichText(
            text: TextSpan(
              children: _buildTextSpans(message.text, context, isUser),
            ),
          ),
        ),
        const SizedBox(height: 3),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message.time,
              style: AppTextStyles.caption.copyWith(
                fontSize: 10,
                color: AppColors.textMuted,
              ),
            ),
            if (isUser) ...[
              const SizedBox(width: 4),
              _DeliveryTick(status: message.deliveryStatus),
            ],
          ],
        ),
      ],
    );
  }

  List<TextSpan> _buildTextSpans(
    String text,
    BuildContext context,
    bool isUser,
  ) {
    final List<TextSpan> spans = [];
    final urlRegex = RegExp(
      r'(https?:\/\/[^\s]+|www\.[^\s]+)',
      caseSensitive: false,
    );

    text.splitMapJoin(
      urlRegex,
      onMatch: (match) {
        final url = match.group(0)!;
        final uriString = url.startsWith('http') ? url : 'https://$url';
        spans.add(
          TextSpan(
            text: url,
            style: AppTextStyles.bodyMedium.copyWith(
              color: isUser ? Colors.white : AppColors.primary,
              decoration: TextDecoration.underline,
              decorationColor: isUser ? Colors.white : AppColors.primary,
            ),
            recognizer: TapGestureRecognizer()
              ..onTap = () async {
                final uri = Uri.tryParse(uriString);
                if (uri != null && await canLaunchUrl(uri)) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              },
          ),
        );
        return '';
      },
      onNonMatch: (nonMatch) {
        spans.add(
          TextSpan(
            text: nonMatch,
            style: AppTextStyles.bodyMedium.copyWith(
              color: isUser ? AppColors.textInverse : AppColors.textPrimary,
              height: 1.4,
            ),
          ),
        );
        return '';
      },
    );
    return spans;
  }
}

class _DeliveryTick extends StatelessWidget {
  final MessageDeliveryStatus status;

  const _DeliveryTick({required this.status});

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case MessageDeliveryStatus.sending:
        return const Icon(
          FeatherIcons.clock,
          size: 12,
          color: AppColors.textMuted,
        );
      case MessageDeliveryStatus.failed:
        return const Icon(
          FeatherIcons.alertCircle,
          size: 12,
          color: AppColors.danger,
        );
      case MessageDeliveryStatus.sent:
        return const Icon(
          FeatherIcons.check,
          size: 13,
          color: AppColors.primary,
        );
    }
  }
}
