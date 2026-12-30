import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/content_card.dart';
import 'package:cribs_arena/widgets/settings_kit.dart';
import 'package:cribs_arena/widgets/status_badge.dart';
import 'package:cribs_arena/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

class LocationSettingsScreen extends StatefulWidget {
  const LocationSettingsScreen({super.key});

  @override
  State<LocationSettingsScreen> createState() => _LocationSettingsScreenState();
}

class _LocationSettingsScreenState extends State<LocationSettingsScreen>
    with WidgetsBindingObserver {
  PermissionStatus _status = PermissionStatus.denied;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkPermissionStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermissionStatus();
    }
  }

  Future<void> _checkPermissionStatus() async {
    try {
      final status = await Permission.location.status;
      if (mounted) setState(() => _status = status);
    } catch (_) {
      // Safe fallback in unit test environments.
    }
  }

  String _getStatusText(PermissionStatus status) {
    switch (status) {
      case PermissionStatus.granted:
        return 'Allowed';
      case PermissionStatus.limited:
        return 'Limited';
      case PermissionStatus.restricted:
        return 'Restricted';
      case PermissionStatus.permanentlyDenied:
        return 'Blocked';
      default:
        return 'Disabled';
    }
  }

  Color _getStatusColor(PermissionStatus status) {
    switch (status) {
      case PermissionStatus.granted:
        return AppColors.success;
      case PermissionStatus.permanentlyDenied:
        return AppColors.danger;
      default:
        return AppColors.warning;
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor(_status);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppHeaderBar(title: 'Location Settings'),
          Expanded(
            child: ListView(
              padding: AppDimens.screenInsets,
              children: [
                ContentCard(
                  backgroundColor: AppColors.primaryLight,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        FeatherIcons.compass,
                        size: 20,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Cribs Arena uses your location to surface nearby agents, accurate map listings, and neighborhood recommendations.',
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.primaryDark,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                SettingsGroup(
                  label: 'Permission Status',
                  children: [
                    SettingsRow(
                      icon: _status == PermissionStatus.granted
                          ? FeatherIcons.mapPin
                          : FeatherIcons.navigation,
                      title: 'Device Location Access',
                      subtitle: 'Manage system GPS permission',
                      accent: statusColor,
                      trailing: StatusBadge(
                        text: _getStatusText(_status),
                        color: statusColor,
                      ),
                      onTap: openAppSettings,
                    ),
                    SettingsRow(
                      icon: FeatherIcons.refreshCw,
                      title: 'Re-check Permission',
                      subtitle: 'Refresh current permission status',
                      onTap: _checkPermissionStatus,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const PrimaryButton(
                  text: 'Open System Settings',
                  icon: Icon(
                    FeatherIcons.externalLink,
                    size: 16,
                    color: AppColors.textInverse,
                  ),
                  onPressed: openAppSettings,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
