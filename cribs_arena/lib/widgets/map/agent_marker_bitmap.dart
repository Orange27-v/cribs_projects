import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/agent.dart';

/// Builds and caches crisp circular [BitmapDescriptor] pins for agents on GoogleMap.
///
/// Renders immediately with initials so pins appear instantaneously, then optionally
/// upgrades to the agent's profile photo once downloaded.
class AgentMarkerBitmapCache {
  final Map<String, BitmapDescriptor> _cache = {};
  final Map<String, ui.Image> _decodedAvatars = {};
  final Set<String> _inFlight = {};

  String _key(int agentId, bool isSelected, bool hasPhoto) =>
      '${agentId}_${isSelected ? 'sel' : 'norm'}_${hasPhoto ? 'img' : 'init'}';

  BitmapDescriptor? getCached(Agent agent, {required bool isSelected}) {
    final hasPhoto = _decodedAvatars.containsKey(agent.agentId);
    return _cache[_key(agent.id, isSelected, hasPhoto)];
  }

  Future<BitmapDescriptor> getOrBuild(
    Agent agent, {
    required bool isSelected,
    VoidCallback? onAvatarLoaded,
  }) async {
    final hasPhoto = _decodedAvatars.containsKey(agent.agentId);
    final cacheKey = _key(agent.id, isSelected, hasPhoto);
    final existing = _cache[cacheKey];
    if (existing != null) return existing;

    // Trigger background avatar fetch if not yet cached
    final photoUrl = AppFormatters.resolveStorageUrl(agent.profilePictureUrl);
    if (!hasPhoto &&
        photoUrl.startsWith('http') &&
        !_inFlight.contains(agent.agentId)) {
      _prefetchAvatar(agent.agentId, photoUrl, onAvatarLoaded);
    }

    final descriptor = await _paintMarker(
      initials: _initialsFor(agent),
      isSelected: isSelected,
      isOnline: agent.loginStatus == 1,
      avatar: _decodedAvatars[agent.agentId],
    );
    _cache[cacheKey] = descriptor;
    return descriptor;
  }

  Future<void> _prefetchAvatar(
    String agentId,
    String url,
    VoidCallback? onLoaded,
  ) async {
    _inFlight.add(agentId);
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
        _decodedAvatars[agentId] = frame.image;
        onLoaded?.call();
      }
    } catch (_) {
      // Keep initials fallback silently on slow/failed avatar loads.
    } finally {
      _inFlight.remove(agentId);
    }
  }

  String _initialsFor(Agent agent) {
    final first = (agent.firstName ?? '').trim();
    final last = (agent.lastName ?? '').trim();
    final f = first.isNotEmpty ? first[0].toUpperCase() : '';
    final l = last.isNotEmpty ? last[0].toUpperCase() : '';
    final combined = '$f$l';
    return combined.isNotEmpty ? combined : 'A';
  }

  Future<BitmapDescriptor> _paintMarker({
    required String initials,
    required bool isSelected,
    required bool isOnline,
    ui.Image? avatar,
  }) async {
    final double size = isSelected ? 120.0 : 96.0;
    final double radius = size * 0.36;
    final Offset center = Offset(size / 2, size / 2 - 4);

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // Subtle soft shadow underneath pin
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: isSelected ? 0.28 : 0.18)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawCircle(center.translate(0, 4), radius, shadowPaint);

    // Pointer tail at bottom
    final tailPath = Path()
      ..moveTo(center.dx - 10, center.dy + radius - 6)
      ..lineTo(center.dx, center.dy + radius + 12)
      ..lineTo(center.dx + 10, center.dy + radius - 6)
      ..close();
    canvas.drawPath(
      tailPath,
      Paint()..color = isSelected ? AppColors.primary : Colors.white,
    );

    // Outer ring
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = isSelected ? AppColors.primary : Colors.white,
    );

    // Inner avatar or initials circle
    final double innerRadius = radius - (isSelected ? 6.0 : 5.0);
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
            fontSize: isSelected ? 28 : 22,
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

    // Online dot indicator
    if (isOnline) {
      final dotCenter = Offset(
        center.dx + innerRadius * 0.72,
        center.dy + innerRadius * 0.72,
      );
      canvas.drawCircle(dotCenter, 9, Paint()..color = Colors.white);
      canvas.drawCircle(dotCenter, 6.5, Paint()..color = AppColors.success);
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage(size.toInt(), size.toInt());
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    final Uint8List pngBytes = byteData!.buffer.asUint8List();
    return BitmapDescriptor.bytes(pngBytes);
  }
}
