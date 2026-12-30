import 'dart:io';

import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/provider/agent_provider.dart';
import 'package:cribs_agents/screens/account/account_verification.dart';
import 'package:cribs_agents/screens/account/change_password_screen.dart';
import 'package:cribs_agents/screens/account/edit_profile_screen.dart';
import 'package:cribs_agents/screens/account/privacy_security_screen.dart';
import 'package:cribs_agents/screens/auth/login_screen.dart';
import 'package:cribs_agents/screens/legal/privacy_policy_screen.dart';
import 'package:cribs_agents/screens/legal/terms_of_service_screen.dart';
import 'package:cribs_agents/screens/settings/location_settings_screen.dart';
import 'package:cribs_agents/screens/settings/notification_settings_screen.dart';
import 'package:cribs_agents/services/auth_service.dart';
import 'package:cribs_agents/utils/error_handler.dart';
import 'package:cribs_agents/utils/snackbar_helper.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/app_network_image.dart';
import 'package:cribs_agents/widgets/settings_kit.dart';
import 'package:cribs_agents/widgets/shimmer_box.dart';
import 'package:cribs_agents/widgets/state_views.dart';
import 'package:cribs_agents/widgets/status_badge.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flash/flash.dart';
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

/// Unified Sendalli-styled Agent Profile & Settings workspace.
class ProfileScreen extends StatefulWidget {
  final AuthService? authService;
  final bool skipInitialFetch;

  const ProfileScreen({
    super.key,
    this.authService,
    this.skipInitialFetch = false,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final AuthService _authService;
  bool _isUploadingAvatar = false;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? AuthService();
    if (!widget.skipInitialFetch) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<AgentProvider>().fetchAgentProfile();
        }
      });
    }
    _retrieveLostData();
  }

  Future<void> _retrieveLostData() async {
    try {
      final response = await ImagePicker().retrieveLostData();
      if (!response.isEmpty && response.file != null) {
        _cropImage(File(response.file!.path));
      }
    } catch (_) {}
  }

  void _showImagePickerOptions() {
    CustomBottomSheet.show(
      context: context,
      initialChildSize: 0.24,
      maxChildSize: 0.3,
      minChildSize: 0.2,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(FeatherIcons.image, color: AppColors.primary),
            title: const Text('Photo Library'),
            onTap: () {
              Navigator.of(context).pop();
              _pickImage(ImageSource.gallery);
            },
          ),
          ListTile(
            leading: const Icon(FeatherIcons.camera, color: AppColors.primary),
            title: const Text('Camera'),
            onTap: () {
              Navigator.of(context).pop();
              _pickImage(ImageSource.camera);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final pickedFile = await ImagePicker().pickImage(source: source);
      if (pickedFile != null) {
        _cropImage(File(pickedFile.path));
      }
    } catch (e) {
      if (!mounted) return;
      SnackbarHelper.showError(
        context,
        ErrorHandler.getErrorMessage(e),
        position: FlashPosition.bottom,
      );
    }
  }

  Future<void> _cropImage(File imageFile) async {
    final croppedFile = await ImageCropper().cropImage(
      sourcePath: imageFile.path,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Crop Profile Photo',
          toolbarColor: AppColors.primary,
          toolbarWidgetColor: AppColors.textInverse,
          initAspectRatio: CropAspectRatioPreset.square,
          lockAspectRatio: true,
        ),
        IOSUiSettings(
          title: 'Crop Profile Photo',
          aspectRatioLockEnabled: true,
        ),
      ],
    );

    if (croppedFile == null || !mounted) return;
    setState(() => _isUploadingAvatar = true);
    try {
      await _authService.updateProfilePicture(File(croppedFile.path));
      if (!mounted) return;
      await context.read<AgentProvider>().fetchAgentProfile();
      if (!mounted) return;
      SnackbarHelper.showSuccess(
        context,
        'Profile photo updated.',
        position: FlashPosition.bottom,
      );
    } catch (e) {
      if (!mounted) return;
      SnackbarHelper.showError(
        context,
        ErrorHandler.getErrorMessage(e),
        position: FlashPosition.bottom,
      );
    } finally {
      if (mounted) setState(() => _isUploadingAvatar = false);
    }
  }

  Future<void> _handleSignOut() async {
    final navigator = Navigator.of(context);
    final agentProvider = context.read<AgentProvider>();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => CustomAlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text(
              'Sign Out',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      await _authService.logout();
      if (!mounted) return;
      agentProvider.clearAgent();
      navigator.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      SnackbarHelper.showError(
        context,
        ErrorHandler.getErrorMessage(e),
        position: FlashPosition.bottom,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hPad = AppDimens.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppHeaderBar(
        title: 'Profile',
        showBack: false,
        showScheduleAndNotifications: true,
      ),
      body: Consumer<AgentProvider>(
        builder: (context, agentProvider, _) {
          if (_isUploadingAvatar ||
              (agentProvider.isLoading && agentProvider.agent == null)) {
            return ListView.separated(
              padding: EdgeInsets.all(hPad),
              itemCount: 4,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, __) => CardContainer(
                padding: const EdgeInsets.all(14),
                borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
                child: const SkeletonListRow(),
              ),
            );
          }

          if (agentProvider.error != null && agentProvider.agent == null) {
            return ErrorStateView(
              title: 'Could not load profile',
              message: agentProvider.error!,
              onRetry: agentProvider.fetchAgentProfile,
            );
          }

          final agent = agentProvider.agent;
          final roleLabel = (agent?.role != null && agent!.role!.isNotEmpty)
              ? agent.role!
              : 'Agent';
          final memberSince = agent?.createdAt != null
              ? DateFormat('MMM yyyy').format(agent!.createdAt!)
              : 'Recent';

          return CustomRefreshIndicator(
            onRefresh: agentProvider.refreshProfile,
            child: ListView(
              padding: EdgeInsets.fromLTRB(hPad, 14, hPad, 24),
              children: [
                CardContainer(
                  padding: const EdgeInsets.all(16),
                  borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Stack(
                            children: [
                              Container(
                                width: 66,
                                height: 66,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.border,
                                    width: AppDimens.borderWidthMedium,
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: AppNetworkImage.avatar(
                                  imagePath: agent?.profilePictureUrl,
                                  width: 66,
                                  height: 66,
                                ),
                              ),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: GestureDetector(
                                  onTap: _showImagePickerOptions,
                                  child: Container(
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: AppColors.surface,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: const Icon(
                                      FeatherIcons.camera,
                                      size: 12,
                                      color: AppColors.textInverse,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  agent?.fullName ?? 'Agent',
                                  style: AppTextStyles.h3.copyWith(fontSize: 17),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if ((agent?.email ?? '').isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    agent!.email,
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    StatusBadge(
                                      text: roleLabel,
                                      color: AppColors.primary,
                                      icon: FeatherIcons.briefcase,
                                    ),
                                    StatusBadge(
                                      text: agentProvider.isVerified
                                          ? 'Verified'
                                          : 'Pending KYC',
                                      color: agentProvider.isVerified
                                          ? AppColors.success
                                          : AppColors.warning,
                                      icon: agentProvider.isVerified
                                          ? FeatherIcons.checkCircle
                                          : FeatherIcons.clock,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(height: 1, color: AppColors.border),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Icon(
                            FeatherIcons.calendar,
                            size: 13,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Member since $memberSince'
                              '${(agent?.area ?? '').isNotEmpty ? ' • ${agent!.area}' : ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                SettingsGroup(
                  label: 'Account',
                  children: [
                    SettingsRow(
                      icon: FeatherIcons.shield,
                      accent: agentProvider.isVerified
                          ? AppColors.success
                          : AppColors.primary,
                      title: 'Account Verification',
                      subtitle: agentProvider.isVerified
                          ? 'Identity checks verified'
                          : 'Complete BVN & NIN verification',
                      value: agentProvider.isVerified ? 'Verified' : 'Pending',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AccountVerificationScreen(),
                        ),
                      ),
                    ),
                    SettingsRow(
                      icon: FeatherIcons.user,
                      title: 'Update Account Details',
                      subtitle: agent?.area ?? 'Edit phone and operating area',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const EditProfileScreen(),
                        ),
                      ),
                    ),
                    SettingsRow(
                      icon: FeatherIcons.lock,
                      accent: AppColors.primaryDark,
                      title: 'Change Password',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ChangePasswordScreen(),
                        ),
                      ),
                    ),
                    SettingsRow(
                      icon: FeatherIcons.shieldOff,
                      accent: AppColors.warning,
                      title: 'Privacy & Security',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PrivacySecurityScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SettingsGroup(
                  label: 'Preferences',
                  children: [
                    SettingsRow(
                      icon: FeatherIcons.bell,
                      accent: AppColors.primaryAccent,
                      title: 'Notification Settings',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const NotificationSettingsScreen(),
                        ),
                      ),
                    ),
                    SettingsRow(
                      icon: FeatherIcons.mapPin,
                      accent: AppColors.success,
                      title: 'Location Settings',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const LocationSettingsScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SettingsGroup(
                  label: 'Legal',
                  children: [
                    SettingsRow(
                      icon: FeatherIcons.fileText,
                      accent: AppColors.textSecondary,
                      title: 'Terms of Service',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const TermsOfServiceScreen(),
                        ),
                      ),
                    ),
                    SettingsRow(
                      icon: FeatherIcons.file,
                      accent: AppColors.textSecondary,
                      title: 'Privacy Policy',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PrivacyPolicyScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SettingsGroup(
                  children: [
                    SettingsRow(
                      icon: FeatherIcons.logOut,
                      title: 'Sign Out',
                      isDestructive: true,
                      onTap: _handleSignOut,
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
