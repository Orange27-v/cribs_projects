import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

/// Hairline-bordered circular map action button matching Cribs Arena.
class MapIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;

  const MapIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(
        side: BorderSide(
          color: AppColors.border,
          width: AppDimens.borderWidth,
        ),
      ),
      elevation: 0,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, color: AppColors.primary, size: 18),
        ),
      ),
    );
  }
}

/// Vertical zoom +/- control pill with hairline borders matching Cribs Arena.
class MapZoomControls extends StatelessWidget {
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;

  const MapZoomControls({
    super.key,
    required this.onZoomIn,
    required this.onZoomOut,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.radius),
        side: const BorderSide(
          color: AppColors.border,
          width: AppDimens.borderWidth,
        ),
      ),
      elevation: 0,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppDimens.radius),
            ),
            onTap: onZoomIn,
            child: const Padding(
              padding: EdgeInsets.all(8),
              child: Icon(FeatherIcons.plus, color: AppColors.primary, size: 18),
            ),
          ),
          Container(
            height: AppDimens.borderWidth,
            width: 22,
            color: AppColors.border,
          ),
          InkWell(
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(AppDimens.radius),
            ),
            onTap: onZoomOut,
            child: const Padding(
              padding: EdgeInsets.all(8),
              child: Icon(FeatherIcons.minus, color: AppColors.primary, size: 18),
            ),
          ),
        ],
      ),
    );
  }
}
