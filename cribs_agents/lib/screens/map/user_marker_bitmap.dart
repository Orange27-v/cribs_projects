import 'dart:async';
import 'dart:collection';
import 'dart:ui' as ui;

import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/utils/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

/// Builds and caches crisp circular [BitmapDescriptor] pins for clients on [GoogleMap].
///
/// Always renders a real user avatar (fetched profile photo when available, or
/// shared [assets/images/default_profile.jpg] when unset), queues concurrent
/// HTTP downloads reliably without starving users past index 4, and disposes
/// native image/picture handles cleanly.
class UserMarkerBitmapCache {
  static const int _maxConcurrentFetches = 6;
  static const String _placeholderAsset = 'assets/images/default_profile.jpg';

  final Map<String, BitmapDescriptor> _placeholderCache = {};
  final Map<String, BitmapDescriptor> _photoCache = {};
  final Map<String, ui.Image> _decodedAvatars = {};
  final Queue<({String userId, String url})> _pendingQueue = Queue();
  final Set<String> _queuedOrAttempted = {};
  int _activeFetches = 0;

  ui.Image? _placeholderAvatar;
  Future<ui.Image?>? _placeholderFuture;
  bool _disposed = false;

  void dispose() {
    _disposed = true;
    for (final img in _decodedAvatars.values) {
      img.dispose();
    }
    _decodedAvatars.clear();
    _placeholderAvatar?.dispose();
    _placeholderAvatar = null;
    _placeholderFuture = null;
    _placeholderCache.clear();
    _photoCache.clear();
    _pendingQueue.clear();
    _queuedOrAttempted.clear();
  }

  Future<BitmapDescriptor> getOrBuild(
    Map<String, dynamic> user, {
    required bool isSelected,
    VoidCallback? onAvatarLoaded,
  }) async {
    final userId = user['id']?.toString() ?? '';
    final isOnline = user['isOnline'] == true;
    final initials = _initialsFor(user['name']?.toString() ?? '');

    final avatar = _decodedAvatars[userId];
    if (avatar != null) {
      final photoKey =
          '${userId}_${isSelected ? 'sel' : 'norm'}_${isOnline ? 'on' : 'off'}';
      final cachedPhoto = _photoCache[photoKey];
      if (cachedPhoto != null) return cachedPhoto;

      final descriptor = await _paintMarker(
        initials: initials,
        isSelected: isSelected,
        isOnline: isOnline,
        avatar: avatar,
      );
      _photoCache[photoKey] = descriptor;
      return descriptor;
    }

    final rawImage = _extractRawImage(user);
    final photoUrl = AppFormatters.resolveStorageUrl(rawImage);
    final isDefaultPlaceholder =
        rawImage.isEmpty || rawImage.contains('default_profile');

    // Queue every non-default HTTP avatar through the bounded worker pool.
    if (!isDefaultPlaceholder &&
        photoUrl.startsWith('http') &&
        userId.isNotEmpty &&
        !_queuedOrAttempted.contains(userId)) {
      _queuedOrAttempted.add(userId);
      _pendingQueue.add((userId: userId, url: photoUrl));
      _drainQueue(onAvatarLoaded);
    }

    // Decode bundled user avatar before first paint so pins never flash letters.
    final placeholder = _placeholderAvatar ?? await _ensurePlaceholderLoaded();
    if (placeholder != null) {
      final sharedKey =
          'ph_${isSelected ? 'sel' : 'norm'}_${isOnline ? 'on' : 'off'}';
      final cached = _placeholderCache[sharedKey];
      if (cached != null) return cached;

      final descriptor = await _paintMarker(
        initials: initials,
        isSelected: isSelected,
        isOnline: isOnline,
        avatar: placeholder,
      );
      _placeholderCache[sharedKey] = descriptor;
      return descriptor;
    }

    // Last-resort fallback only if asset bundle could not be decoded.
    final initKey =
        '${initials}_${isSelected ? 'sel' : 'norm'}_${isOnline ? 'on' : 'off'}';
    final cachedInitials = _placeholderCache[initKey];
    if (cachedInitials != null) return cachedInitials;

    final descriptor = await _paintMarker(
      initials: initials,
      isSelected: isSelected,
      isOnline: isOnline,
      avatar: null,
    );
    _placeholderCache[initKey] = descriptor;
    return descriptor;
  }

  String _extractRawImage(Map<String, dynamic> user) {
    for (final key in const [
      'image',
      'profile_picture_url',
      'profile_image',
      'avatar',
      'photo_url',
    ]) {
      final value = user[key]?.toString().trim() ?? '';
      if (value.isNotEmpty && value != 'null') {
        return value;
      }
    }
    return '';
  }

  Future<ui.Image?> _ensurePlaceholderLoaded() {
    if (_placeholderAvatar != null) {
      return Future.value(_placeholderAvatar);
    }
    return _placeholderFuture ??= _decodePlaceholderAsset();
  }

  Future<ui.Image?> _decodePlaceholderAsset() async {
    try {
      final data = await rootBundle.load(_placeholderAsset);
      if (_disposed) return null;
      final codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(),
        targetWidth: 96,
        targetHeight: 96,
      );
      try {
        final frame = await codec.getNextFrame();
        if (_disposed) {
          frame.image.dispose();
          return null;
        }
        _placeholderAvatar = frame.image;
        return frame.image;
      } finally {
        codec.dispose();
      }
    } catch (_) {
      return null;
    }
  }

  void _drainQueue(VoidCallback? onLoaded) {
    while (!_disposed &&
        _activeFetches < _maxConcurrentFetches &&
        _pendingQueue.isNotEmpty) {
      final item = _pendingQueue.removeFirst();
      _prefetchAvatar(item.userId, item.url, onLoaded);
    }
  }

  Future<void> _prefetchAvatar(
    String userId,
    String url,
    VoidCallback? onLoaded,
  ) async {
    _activeFetches++;
    try {
      final response = await http
          .get(Uri.parse(Uri.encodeFull(url)))
          .timeout(const Duration(seconds: 6));
      if (_disposed) return;

      if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
        final codec = await ui.instantiateImageCodec(
          response.bodyBytes,
          targetWidth: 96,
          targetHeight: 96,
        );
        try {
          final frame = await codec.getNextFrame();
          if (_disposed) {
            frame.image.dispose();
            return;
          }
          _decodedAvatars[userId] = frame.image;
          onLoaded?.call();
        } finally {
          codec.dispose();
        }
      }
    } catch (_) {
      // Keep crisp shared avatar on failed/slow image loads.
    } finally {
      _activeFetches = (_activeFetches - 1).clamp(0, _maxConcurrentFetches);
      _drainQueue(onLoaded);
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

    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: isSelected ? 0.3 : 0.2)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawCircle(center.translate(0, 4), radius, shadowPaint);

    final ringColor = isSelected ? AppColors.primary : Colors.white;

    final tailPath = Path()
      ..moveTo(center.dx - 11, center.dy + radius - 6)
      ..lineTo(center.dx, center.dy + radius + 13)
      ..lineTo(center.dx + 11, center.dy + radius - 6)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = ringColor);

    canvas.drawCircle(center, radius, Paint()..color = ringColor);

    if (!isSelected) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = AppColors.primary.withValues(alpha: 0.22)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    final double innerRadius = radius - (isSelected ? 4.5 : 3.5);
    if (avatar != null) {
      canvas.save();
      final clipPath = Path()
        ..addOval(Rect.fromCircle(center: center, radius: innerRadius));
      canvas.clipPath(clipPath);
      canvas.drawCircle(center, innerRadius, Paint()..color = Colors.white);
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
    try {
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final Uint8List pngBytes = byteData!.buffer.asUint8List();
      return BitmapDescriptor.bytes(pngBytes);
    } finally {
      image.dispose();
      picture.dispose();
    }
  }
}
