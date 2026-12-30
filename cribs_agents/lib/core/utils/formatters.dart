import 'package:intl/intl.dart';
import '../config/app_config.dart';

/// Shared currency, timestamp, distance, and URL helpers across Cribs Agents.
class AppFormatters {
  AppFormatters._();

  static final NumberFormat _currencyFormatter = NumberFormat('#,##0', 'en_NG');

  static String formatNaira(num amount) =>
      '₦${_currencyFormatter.format(amount.round())}';

  static String formatCompactNaira(num amount) {
    if (amount >= 1000000000) {
      return '₦${(amount / 1000000000).toStringAsFixed(1)}B';
    }
    if (amount >= 1000000) {
      final val = amount / 1000000;
      return '₦${val % 1 == 0 ? val.toInt() : val.toStringAsFixed(1)}M';
    }
    if (amount >= 1000) {
      final val = amount / 1000;
      return '₦${val % 1 == 0 ? val.toInt() : val.toStringAsFixed(0)}K';
    }
    return formatNaira(amount);
  }

  static String formatDistance(double? distanceKm) {
    if (distanceKm == null || distanceKm <= 0) return '';
    if (distanceKm < 1) return '${(distanceKm * 1000).round()}m';
    return '${distanceKm.toStringAsFixed(1)}km';
  }

  static String formatChatListTime(String? isoString) {
    if (isoString == null || isoString.isEmpty) return '';
    try {
      final dt = DateTime.parse(isoString).toLocal();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final targetDay = DateTime(dt.year, dt.month, dt.day);
      final diffDays = today.difference(targetDay).inDays;

      if (diffDays == 0) return DateFormat.jm().format(dt);
      if (diffDays == 1) return 'Yesterday';
      if (diffDays < 7) return DateFormat.E().format(dt);
      return DateFormat.MMMd().format(dt);
    } catch (_) {
      return '';
    }
  }

  /// Safely resolves backend storage paths without producing `//storage` double slashes.
  static String resolveStorageUrl(String? path, {bool isProperty = false}) {
    if (path == null || path.trim().isEmpty) return '';
    final trimmed = path.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }

    final clean = trimmed.startsWith('/') ? trimmed.substring(1) : trimmed;
    final base = AppConfig.mainBaseUrl;

    if (clean.startsWith('storage/')) {
      return '$base$clean';
    }
    if (clean.startsWith('assets/')) {
      return clean;
    }
    if (clean.contains('/')) {
      return '${base}storage/$clean';
    }
    final folder = isProperty ? 'property_images' : 'profile_pictures';
    return '${base}storage/$folder/$clean';
  }
}
