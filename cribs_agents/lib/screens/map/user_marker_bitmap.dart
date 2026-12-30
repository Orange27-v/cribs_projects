import 'dart:async';
import 'dart:ui' as ui;

import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/utils/formatters.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

/// Builds and caches crisp circular [BitmapDescriptor] pins for clients on [GoogleMap].
///
/// Renders immediately with high-contrast initials so pins appear instantaneously,
/// then upgrades to the client's profile photo once fetched over HTTP.
class UserMarkerBitmapCache {
  final Map<String, BitmapDescriptor> _cache = {};
  final Map<String, ui.Image> _decodedAvatars = {};
  final Set<String> _inFlight = {};

  String _key(String userId, bool isSelected, bool isOnline, bool hasPhoto) =>
      '${userId}_${isSelected ? 'sel' : 'norm'}_${isOnline ? 'on' : 'off'}_${hasPhoto ? 'img' : 'init'}';

  Future<BitmapDescriptor> getOrBuild(
    Map<String, dynamic> user, {
    required bool isSelected,
    VoidCallback? onAvatarLoaded,
  }) async {
    final userId = user['id']?.toString() ?? '';
    final isOnline = user['isOnline'] == true;
    final hasPhoto = _decodedAvatars.containsKey(userId);
    final cacheKey = _key(userId, isSelected, isOnline, hasPhoto);
    final existing = _cache[cacheKey];
    if (existing != null) return existing;

    final rawImage = user['image']?.toString() ?? '';
    final photoUrl = AppFormatters.resolveStorageUrl(rawImage);
    final isDefaultPlaceholder =
        rawImage.trim().isEmpty || rawImage.contains('default_profile');

    if (!hasPhoto &&
        !isDefaultPlaceholder &&
        photoUrl.startsWith('http') &&
        !_inFlight.contains(userId)) {
      _prefetchAvatar(userId, photoUrl, onAvatarLoaded);
    }

    final descriptor = await _paintMarker(
      initials: _initialsFor(user['name']?.toString() ?? ''),
      isSelected: isSelected,
      isOnline: isOnline,
      avatar: _decodedAvatars[userId],
    );
    _cache[cacheKey] = descriptor;
    return descriptor;
  }

  Future<void> _prefetchAvatar(
    String userId,
    String url,
    VoidCallback? onLoaded,
  ) async {
    if (userId.isEmpty) return;
    _inFlight.add(userId);
    try {
      final response =
          await http.get(Uri.parse(url)).timeout(const Duration(seconds: 6));
      if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
        final codec = await ui.instantiateImageCodec(
          response.bodyBytes,
          targetWidth: 112,
          targetHeight: 112,
        );
        final frame = await codec.getNextFrame();
        _decodedAvatars[userId] = frame.image;
        onLoaded?.call();
      }
    } catch (_) {
      // Keep crisp initials marker on failed/slow image loads.
    } finally {
      _inFlight.remove(userId);
    }
  }

  String _initialsFor(String fullName) {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'C';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  Future<BitmapDescriptor> _paintMarker({
    required String initials,
    required bool isSelected,
    required bool isOnline,
    ui.Image? avatar,
  }) async {
    final double size = isSelected ? 124.0 : 104.0;
    final double radius = size * 0.36;
    final Offset center = Offset(size / 2, size / 2 - 5);

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // Soft drop shadow for contrast over bright map tiles.
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: isSelected ? 0.3 : 0.2)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawCircle(center.translate(0, 4), radius, shadowPaint);

    final ringColor = isSelected ? AppColors.primary : Colors.white;

    // Pointer tail at bottom of pin.
    final tailPath = Path()
      ..moveTo(center.dx - 11, center.dy + radius - 6)
      ..lineTo(center.dx, center.dy + radius + 13)
      ..lineTo(center.dx + 11, center.dy + radius - 6)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = ringColor);

    // Outer halo ring.
    canvas.drawCircle(center, radius, Paint()..color = ringColor);

    // Subtle colored hairline border around unselected white pins for crisp separation.
    if (!isSelected) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = AppColors.primary.withValues(alpha: 0.25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }

    final double innerRadius = radius - (isSelected ? 6.5 : 5.5);
    if (avatar != null) {
      canvas.save();
      final clipPath = Path()
        ..addOval(Rect.fromCircle(center: center, radius: innerRadius));
      canvas.clipPath(clipPath);
      paintImage(
        canvas: canvas,
        rect: Rect.fromCircle(center: center, radius: innerRadius),
        image: avatar,
        fit: BoxFit.cover,
      );
      canvas.restore();
    } else {
      canvas.drawCircle(
        center,
        innerRadius,
        Paint()..color = AppColors.primaryLight,
      );
      final textPainter = TextPainter(
        text: TextSpan(
          text: initials,
          style: TextStyle(
            color: AppColors.primaryDark,
            fontSize: isSelected ? 29 : 23,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(
        canvas,
        Offset(
          center.dx - textPainter.width / 2,
          center.dy - textPainter.height / 2,
        ),
      );
    }

    if (isOnline) {
      final dotCenter = Offset(
        center.dx + innerRadius * 0.72,
        center.dy + innerRadius * 0.72,
      );
      canvas.drawCircle(dotCenter, 9.5, Paint()..color = Colors.white);
      canvas.drawCircle(dotCenter, 7.0, Paint()..color = AppColors.success);
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage(size.toInt(), size.toInt());
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    final Uint8List pngBytes = byteData!.buffer.asUint8List();
    return BitmapDescriptor.bytes(pngBytes);
  }
}
