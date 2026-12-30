import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Centered day pill separator between message groups.
class ChatDateSeparator extends StatelessWidget {
  final String label;

  const ChatDateSeparator({super.key, required this.label});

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

/// Flat hairline-bordered text bubble matching Cribs Arena's chat design.
class AgentTextMessageBubble extends StatelessWidget {
  final String text;
  final String time;
  final bool isMe;

  const AgentTextMessageBubble({
    super.key,
    required this.text,
    required this.time,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.76,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isMe ? AppColors.primary : AppColors.surface,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(isMe ? 16 : 4),
              bottomRight: Radius.circular(isMe ? 4 : 16),
            ),
            border: isMe
                ? null
                : Border.all(
                    color: AppColors.border,
                    width: AppDimens.borderWidth,
                  ),
          ),
          child: RichText(
            text: TextSpan(
              children: _buildTextSpans(text, context, isMe),
            ),
          ),
        ),
        if (time.isNotEmpty) ...[
          const SizedBox(height: 3),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                time,
                style: AppTextStyles.caption.copyWith(
                  fontSize: 10,
                  color: AppColors.textMuted,
                ),
              ),
              if (isMe) ...[
                const SizedBox(width: 4),
                const Icon(
                  FeatherIcons.check,
                  size: 12,
                  color: AppColors.primary,
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }

  List<TextSpan> _buildTextSpans(
    String value,
    BuildContext context,
    bool sentByMe,
  ) {
    final spans = <TextSpan>[];
    final urlRegex = RegExp(
      r'(https?:\/\/[^\s]+|www\.[^\s]+)',
      caseSensitive: false,
    );

    value.splitMapJoin(
      urlRegex,
      onMatch: (match) {
        final url = match.group(0)!;
        final uriString = url.startsWith('http') ? url : 'https://$url';
        spans.add(
          TextSpan(
            text: url,
            style: AppTextStyles.bodyMedium.copyWith(
              color: sentByMe ? AppColors.textInverse : AppColors.primary,
              decoration: TextDecoration.underline,
              decorationColor:
                  sentByMe ? AppColors.textInverse : AppColors.primary,
            ),
            recognizer: TapGestureRecognizer()
              ..onTap = () async {
                final uri = Uri.tryParse(uriString);
                if (uri != null && await canLaunchUrl(uri)) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                } else if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Could not open $url')),
                  );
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
              color: sentByMe ? AppColors.textInverse : AppColors.textPrimary,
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
