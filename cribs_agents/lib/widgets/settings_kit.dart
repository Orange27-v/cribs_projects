import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

/// Clean Sendalli-inspired Settings & Verification Design Kit for Cribs Agents.
class IconTile extends StatelessWidget {
  final IconData icon;
  final Color tone;
  final double size;
  final double iconSize;
  final bool isCircle;

  const IconTile({
    super.key,
    required this.icon,
    this.tone = AppColors.primary,
    this.size = 38.0,
    this.iconSize = 18.0,
    this.isCircle = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.11),
        shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isCircle ? null : BorderRadius.circular(10),
      ),
      child: Icon(icon, size: iconSize, color: tone),
    );
  }
}

/// Grouped white card with uppercase muted section header and inset dividers.
class SettingsGroup extends StatelessWidget {
  final String? label;
  final List<Widget> children;
  final EdgeInsetsGeometry padding;

  const SettingsGroup({
    super.key,
    this.label,
    required this.children,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null && label!.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text(
              label!.toUpperCase(),
              style: AppTextStyles.caption.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: AppColors.textMuted,
              ),
            ),
          ),
        ],
        Container(
          padding: padding,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppDimens.radius),
            border: Border.all(
              color: AppColors.border,
              width: AppDimens.borderWidth,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                children[i],
                if (i != children.length - 1)
                  Padding(
                    padding: const EdgeInsets.only(left: 66),
                    child: Divider(
                      height: 0.5,
                      thickness: 0.5,
                      color: AppColors.border.withValues(alpha: 0.8),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Tappable settings row with tinted Feather icon tile, optional subtitle/value/trailing.
class SettingsRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? value;
  final Color accent;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool isDestructive;

  const SettingsRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.value,
    this.accent = AppColors.primary,
    this.trailing,
    this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final tone = isDestructive ? AppColors.danger : accent;
    final enabled = onTap != null;

    return Material(
      color: AppColors.surface,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              IconTile(
                icon: icon,
                tone: enabled ? tone : AppColors.textMuted,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyLarge.copyWith(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: isDestructive
                            ? AppColors.danger
                            : (enabled
                                ? AppColors.textPrimary
                                : AppColors.textMuted),
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (value != null && value!.isNotEmpty) ...[
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 120),
                  child: Text(
                    value!,
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ],
              if (!isDestructive && onTap != null) ...[
                const SizedBox(width: 6),
                const Icon(
                  FeatherIcons.chevronRight,
                  size: 17,
                  color: AppColors.textMuted,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Toggle switch row inside a [SettingsGroup].
class SettingsSwitchRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? description;
  final Color accent;
  final bool value;
  final ValueChanged<bool> onChanged;

  const SettingsSwitchRow({
    super.key,
    required this.icon,
    required this.title,
    this.description,
    this.accent = AppColors.primary,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          IconTile(icon: icon, tone: accent),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.bodyLarge.copyWith(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (description != null && description!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    description!,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch(
            value: value,
            onChanged: onChanged,
            activeTrackColor: AppColors.primary,
            activeThumbColor: AppColors.textInverse,
          ),
        ],
      ),
    );
  }
}

/// Maps legacy SVG asset paths onto crisp [FeatherIcons].
IconData featherIconForAssetPath(String svgPath) {
  final lower = svgPath.toLowerCase();
  if (lower.contains('calender') || lower.contains('calendar')) {
    return FeatherIcons.calendar;
  }
  if (lower.contains('notification') || lower.contains('bell')) {
    return FeatherIcons.bell;
  }
  if (lower.contains('chat') || lower.contains('message')) {
    return FeatherIcons.messageCircle;
  }
  if (lower.contains('house') || lower.contains('home')) {
    return FeatherIcons.home;
  }
  if (lower.contains('map')) return FeatherIcons.mapPin;
  if (lower.contains('finger_print') || lower.contains('shield')) {
    return FeatherIcons.shield;
  }
  if (lower.contains('profile') || lower.contains('user')) {
    return FeatherIcons.user;
  }
  if (lower.contains('group') || lower.contains('lead')) {
    return FeatherIcons.users;
  }
  if (lower.contains('lock')) return FeatherIcons.lock;
  if (lower.contains('file')) return FeatherIcons.fileText;
  if (lower.contains('eye')) return FeatherIcons.eye;
  if (lower.contains('tag')) return FeatherIcons.tag;
  if (lower.contains('block')) return FeatherIcons.slash;
  if (lower.contains('logout')) return FeatherIcons.logOut;
  if (lower.contains('success') || lower.contains('verified')) {
    return FeatherIcons.checkCircle;
  }
  if (lower.contains('coin') ||
      lower.contains('wallet') ||
      lower.contains('card')) {
    return FeatherIcons.creditCard;
  }
  if (lower.contains('star') || lower.contains('review')) {
    return FeatherIcons.star;
  }
  return FeatherIcons.chevronRight;
}
