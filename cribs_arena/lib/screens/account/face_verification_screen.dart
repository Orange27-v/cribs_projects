import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/settings_kit.dart';
import 'package:cribs_arena/widgets/status_badge.dart';
import 'package:cribs_arena/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

class FaceVerificationScreen extends StatelessWidget {
  const FaceVerificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppHeaderBar(title: 'Face Liveness Check'),
          Expanded(
            child: ListView(
              padding: AppDimens.screenInsets,
              children: [
                const SizedBox(height: 12),
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.25),
                        width: 2,
                      ),
                    ),
                    child: const CircleAvatar(
                      radius: 68,
                      backgroundImage:
                          AssetImage('assets/images/default_profile.jpg'),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Center your face in good lighting',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.h3,
                ),
                const SizedBox(height: 4),
                Text(
                  'Complete each guided gesture below to confirm liveness.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall,
                ),
                const SizedBox(height: 22),
                const SettingsGroup(
                  label: 'Liveness Steps',
                  children: [
                    _LivenessRow(label: 'Smile naturally', completed: true),
                    _LivenessRow(label: 'Blink twice', completed: true),
                    _LivenessRow(label: 'Turn head right', completed: true),
                    _LivenessRow(label: 'Turn head left', completed: true),
                  ],
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                  text: 'Done',
                  icon: const Icon(
                    FeatherIcons.check,
                    size: 16,
                    color: AppColors.textInverse,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LivenessRow extends StatelessWidget {
  final String label;
  final bool completed;

  const _LivenessRow({required this.label, required this.completed});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          IconTile(
            icon: completed ? FeatherIcons.checkCircle : FeatherIcons.circle,
            tone: completed ? AppColors.success : AppColors.textMuted,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.bodyLarge.copyWith(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          StatusBadge(
            text: completed ? 'Ready' : 'Pending',
            color: completed ? AppColors.success : AppColors.textSecondary,
            backgroundColor:
                completed ? AppColors.successLight : AppColors.surfaceSubtle,
          ),
        ],
      ),
    );
  }
}
