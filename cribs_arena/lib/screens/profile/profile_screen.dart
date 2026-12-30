import 'dart:async';
import 'dart:io';

import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/core/navigation/app_navigator.dart';
import 'package:cribs_arena/provider/user_provider.dart';
import 'package:cribs_arena/screens/account/account_verification.dart';
import 'package:cribs_arena/screens/account/change_password_screen.dart';
import 'package:cribs_arena/screens/account/edit_profile_screen.dart';
import 'package:cribs_arena/screens/account/privacy_security_screen.dart';
import 'package:cribs_arena/screens/auth/login_screen.dart';
import 'package:cribs_arena/screens/legal/privacy_policy_screen.dart';
import 'package:cribs_arena/screens/legal/terms_of_service_screen.dart';
import 'package:cribs_arena/screens/schedule/schedule_screen.dart';
import 'package:cribs_arena/screens/settings/location_settings_screen.dart';
import 'package:cribs_arena/screens/settings/notification_settings_screen.dart';
import 'package:cribs_arena/screens/settings/search_preferences_screen.dart';
import 'package:cribs_arena/screens/support/customer_support_screen.dart';
import 'package:cribs_arena/screens/support/help_faq_screen.dart';
import 'package:cribs_arena/services/inspection_service.dart';
import 'package:cribs_arena/services/user_auth_service.dart';
import 'package:cribs_arena/services/user_service.dart';
import 'package:cribs_arena/utils/error_handler.dart';
import 'package:cribs_arena/utils/snackbar_helper.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/content_card.dart';
import 'package:cribs_arena/widgets/settings_kit.dart';
import 'package:cribs_arena/widgets/state_views.dart';
import 'package:cribs_arena/widgets/status_badge.dart';
import 'package:cribs_arena/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flash/flash.dart';
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final UserAuthService _authService = UserAuthService();
  final UserService _userService = UserService();
  final InspectionService _inspectionService = InspectionService();

  bool _isLoading = false;
  int _upcomingInspections = 0;
  StreamSubscription<int>? _inspectionCountSubscription;

  @override
  void initState() {
    super.initState();
    _retrieveLostData();
    _inspectionCountSubscription =
        _inspectionService.getUpcomingInspectionsCountStream().listen((count) {
      if (mounted) setState(() => _upcomingInspections = count);
    });
  }

  Future<void> _retrieveLostData() async {
    try {
      final LostDataResponse response = await ImagePicker().retrieveLostData();
      if (!response.isEmpty && response.file != null) {
        _cropImage(File(response.file!.path));
      }
    } catch (_) {
      // Safe no-op in widget test / unsupported environments.
    }
  }

  @override
  void dispose() {
    _inspectionCountSubscription?.cancel();
    super.dispose();
  }

  Future<void> _refreshUserData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    final userProvider = Provider.of<UserProvider>(context, listen: false);
    try {
      final userData = await _authService.fetchUserData();
      if (!mounted) return;
      if (userData['data'] != null) {
        userProvider.setUser(userData['data']);
      }
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(
          context,
          ErrorHandler.getErrorMessage(e),
          position: FlashPosition.bottom,
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showImagePickerOptions() {
    CustomBottomSheet.show(
      context: context,
      initialChildSize: 0.25,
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
    final pickedFile = await ImagePicker().pickImage(source: source);
    if (pickedFile != null) {
      _cropImage(File(pickedFile.path));
    }
  }

  Future<void> _cropImage(File imageFile) async {
    final croppedFile = await ImageCropper().cropImage(
      sourcePath: imageFile.path,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Crop Image',
          toolbarColor: AppColors.primary,
          toolbarWidgetColor: Colors.white,
          initAspectRatio: CropAspectRatioPreset.square,
          lockAspectRatio: false,
        ),
        IOSUiSettings(title: 'Crop Image'),
      ],
    );

    if (croppedFile == null || !mounted) return;
    setState(() => _isLoading = true);

    try {
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      if (userProvider.user == null) {
        throw Exception('User data not available for profile update.');
      }

      final response = await _userService.updateUserProfile(
        imageFile: File(croppedFile.path),
      );
      if (!mounted) return;

      if (response['data'] != null) {
        userProvider.setUser(response['data']);
      }
      SnackbarHelper.showSuccess(
        context,
        'Profile picture updated successfully',
        position: FlashPosition.bottom,
      );
    } catch (e) {
      if (!mounted) return;
      SnackbarHelper.showError(
        context,
        getErrorMessage(e),
        position: FlashPosition.bottom,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _formatMemberSince(dynamic dateValue) {
    if (dateValue == null || dateValue.toString().isEmpty) {
      return 'Cribs Arena Member';
    }
    try {
      final date = dateValue is DateTime
          ? dateValue
          : DateTime.parse(dateValue.toString());
      return 'Member since ${DateFormat('MMMM yyyy').format(date)}';
    } catch (_) {
      return 'Cribs Arena Member';
    }
  }

  Future<void> _handleSignOut() async {
    if (!mounted) return;
    final navigator = Navigator.of(context);
    final userProvider = Provider.of<UserProvider>(context, listen: false);

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Sign Out',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;
    setState(() => _isLoading = true);

    try {
      await _authService.logout();
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      if (!mounted) return;
      userProvider.clearUser();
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
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();
    final user = userProvider.user;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppHeaderBar(
            title: 'Settings & Profile',
            showBack: false,
            showScheduleAndNotifications: true,
          ),
          Expanded(
            child: _isLoading
                ? const LoadingIndicatorView(message: 'Loading profile...')
                : user == null
                    ? ErrorStateView(
                        icon: FeatherIcons.user,
                        title: 'Profile Unavailable',
                        message: 'Tap retry to load your account details.',
                        onRetry: _refreshUserData,
                      )
                    : RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: _refreshUserData,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: AppDimens.screenInsets,
                          children: [
                            _buildIdentityCard(user, userProvider.isVerified),
                            const SizedBox(height: 20),
                            SettingsGroup(
                              label: 'Account',
                              children: [
                                SettingsRow(
                                  icon: FeatherIcons.shield,
                                  title: 'Account Verification',
                                  subtitle: userProvider.isVerified
                                      ? 'NIN & BVN verified'
                                      : 'Complete NIN or BVN verification',
                                  accent: userProvider.isVerified
                                      ? AppColors.success
                                      : AppColors.primary,
                                  trailing: userProvider.isVerified
                                      ? const StatusBadge(
                                          text: 'Verified',
                                          icon: FeatherIcons.checkCircle,
                                          backgroundColor:
                                              AppColors.successLight,
                                          color: AppColors.success,
                                        )
                                      : null,
                                  onTap: () => AppNavigator.push(
                                    context,
                                    const AccountVerificationScreen(),
                                  ),
                                ),
                                SettingsRow(
                                  icon: FeatherIcons.user,
                                  title: 'Edit Account Details',
                                  subtitle: 'Name, phone number, and area',
                                  onTap: () => AppNavigator.push(
                                    context,
                                    const EditProfileScreen(),
                                  ),
                                ),
                                SettingsRow(
                                  icon: FeatherIcons.lock,
                                  title: 'Change Password',
                                  subtitle: 'Update your login credentials',
                                  onTap: () => AppNavigator.push(
                                    context,
                                    const ChangePasswordScreen(),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            SettingsGroup(
                              label: 'Preferences',
                              children: [
                                SettingsRow(
                                  icon: FeatherIcons.sliders,
                                  title: 'Search Preferences',
                                  subtitle:
                                      'Listing type, budget, and property filters',
                                  onTap: () => AppNavigator.push(
                                    context,
                                    const SearchPreferencesScreen(),
                                  ),
                                ),
                                SettingsRow(
                                  icon: FeatherIcons.bell,
                                  title: 'Notification Settings',
                                  subtitle: 'Push, message, and price alerts',
                                  onTap: () => AppNavigator.push(
                                    context,
                                    const NotificationSettingsScreen(),
                                  ),
                                ),
                                SettingsRow(
                                  icon: FeatherIcons.mapPin,
                                  title: 'Location Settings',
                                  subtitle: 'Manage GPS discovery permissions',
                                  onTap: () => AppNavigator.push(
                                    context,
                                    const LocationSettingsScreen(),
                                  ),
                                ),
                                SettingsRow(
                                  icon: FeatherIcons.eyeOff,
                                  title: 'Privacy & Security',
                                  subtitle: 'Visibility, 2FA, and account safety',
                                  onTap: () => AppNavigator.push(
                                    context,
                                    const PrivacySecurityScreen(),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            SettingsGroup(
                              label: 'Support & Legal',
                              children: [
                                SettingsRow(
                                  icon: FeatherIcons.helpCircle,
                                  title: 'Help & FAQ',
                                  subtitle: 'Guides and common questions',
                                  onTap: () => AppNavigator.push(
                                    context,
                                    const HelpFaqScreen(),
                                  ),
                                ),
                                SettingsRow(
                                  icon: FeatherIcons.headphones,
                                  title: 'Customer Support',
                                  subtitle: 'Contact support or report issues',
                                  onTap: () => AppNavigator.push(
                                    context,
                                    const CustomerSupportScreen(),
                                  ),
                                ),
                                SettingsRow(
                                  icon: FeatherIcons.fileText,
                                  title: 'Terms of Service',
                                  onTap: () => AppNavigator.push(
                                    context,
                                    const TermsOfServiceScreen(),
                                  ),
                                ),
                                SettingsRow(
                                  icon: FeatherIcons.shieldOff,
                                  title: 'Privacy Policy',
                                  onTap: () => AppNavigator.push(
                                    context,
                                    const PrivacyPolicyScreen(),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 22),
                            OutlinedButton.icon(
                              onPressed: _handleSignOut,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.danger,
                                side: BorderSide(
                                  color:
                                      AppColors.danger.withValues(alpha: 0.35),
                                  width: AppDimens.borderWidth,
                                ),
                                backgroundColor: AppColors.surface,
                                minimumSize: const Size.fromHeight(48),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppDimens.radiusPill,
                                  ),
                                ),
                              ),
                              icon: const Icon(FeatherIcons.logOut, size: 17),
                              label: const Text(
                                'Sign Out',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildIdentityCard(Map<String, dynamic> user, bool isVerified) {
    final profilePictureUrl = user['profile_picture_url']?.toString();
    final fullName = user['full_name']?.toString() ?? 'Cribs Arena User';
    final email = user['email']?.toString() ?? '';

    return ContentCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          ProfileAvatarWithBadge(
            imageProvider: getResolvedImageProvider(profilePictureUrl),
            radius: 30,
            onBadgeTap: _showImagePickerOptions,
            badgeIcon: FeatherIcons.camera,
            badgeColor: AppColors.primary,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        fullName,
                        style: AppTextStyles.h3.copyWith(fontSize: 16),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isVerified)
                      const Icon(
                        FeatherIcons.checkCircle,
                        size: 16,
                        color: AppColors.success,
                      ),
                  ],
                ),
                if (email.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    email,
                    style: AppTextStyles.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  _formatMemberSince(user['created_at']),
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: () => AppNavigator.push(context, const MyScheduleScreen()),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$_upcomingInspections',
                    style: AppTextStyles.h3.copyWith(
                      color: AppColors.primary,
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    'Visits',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.primary,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
