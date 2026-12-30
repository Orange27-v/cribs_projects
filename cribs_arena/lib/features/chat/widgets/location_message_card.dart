import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimens.dart';
import '../../../core/constants/app_text_styles.dart';
import '../models/chat_models.dart';
import 'message_bubble.dart';

/// Lightweight location preview card for chat lists.
///
/// Replaces heavy embedded GoogleMap platform views inside ListView items with
/// a crisp vector grid preview + tap-to-open Google Maps.
class LocationMessageCard extends StatelessWidget {
  final ChatMessage message;
  final bool isUser;

  const LocationMessageCard({
    super.key,
    required this.message,
    required this.isUser,
  });

  @override
  Widget build(BuildContext context) {
    final coords = message.parsedLocation;
    if (coords == null) {
      return TextMessageBubble(message: message, isUser: isUser);
    }

    final lat = coords['lat']!;
    final lon = coords['lon']!;

    return Column(
      crossAxisAlignment:
          isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => _openInMaps(lat, lon),
          child: Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.72,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
              border: Border.all(
                color: AppColors.border,
                width: AppDimens.borderWidth,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 112,
                  child: Stack(
                    children: [
                      CustomPaint(
                        size: Size.infinite,
                        painter: _MapGridPainter(),
                      ),
                      Center(
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: Icon(
                              FeatherIcons.mapPin,
                              color: AppColors.primary,
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  color: isUser ? AppColors.primary : AppColors.primaryLight,
                  child: Row(
                    children: [
                      Icon(
                        FeatherIcons.map,
                        size: 16,
                        color: isUser
                            ? AppColors.textInverse
                            : AppColors.primaryDark,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Shared Location',
                              style: AppTextStyles.button.copyWith(
                                fontSize: 13,
                                color: isUser
                                    ? AppColors.textInverse
                                    : AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              '${lat.toStringAsFixed(4)}, ${lon.toStringAsFixed(4)}',
                              style: AppTextStyles.caption.copyWith(
                                fontSize: 10,
                                color: isUser
                                    ? AppColors.textInverse
                                        .withValues(alpha: 0.8)
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        FeatherIcons.externalLink,
                        size: 15,
                        color: isUser
                            ? AppColors.textInverse
                            : AppColors.primaryDark,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          message.time,
          style: AppTextStyles.caption.copyWith(
            fontSize: 10,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }

  Future<void> _openInMaps(double lat, double lon) async {
    final uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=$lat,$lon');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

class _MapGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFF1F6FB),
    );
    final linePaint = Paint()
      ..color = const Color(0xFFDCE7F3)
      ..strokeWidth = 1.0;

    for (double x = 20; x < size.width; x += 24) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
    }
    for (double y = 18; y < size.height; y += 22) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }

    final roadPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 6.0;
    canvas.drawLine(
      Offset(0, size.height * 0.65),
      Offset(size.width, size.height * 0.3),
      roadPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.35, 0),
      Offset(size.width * 0.6, size.height),
      roadPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
