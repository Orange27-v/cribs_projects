import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/services/user_service.dart';
import 'package:cribs_arena/utils/snackbar_helper.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/settings_kit.dart';
import 'package:cribs_arena/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flash/flash.dart';
import 'package:flutter/material.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final TextEditingController _currentPasswordController =
      TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmNewPasswordController =
      TextEditingController();
  final UserService _userService = UserService();
  bool _isLoading = false;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmNewPasswordController.dispose();
    _userService.dispose();
    super.dispose();
  }

  Future<void> _handleChangePassword() async {
    if (_currentPasswordController.text.isEmpty ||
        _newPasswordController.text.isEmpty ||
        _confirmNewPasswordController.text.isEmpty) {
      SnackbarHelper.showError(
        context,
        'All fields are required.',
        position: FlashPosition.bottom,
      );
      return;
    }

    if (_newPasswordController.text != _confirmNewPasswordController.text) {
      SnackbarHelper.showError(
        context,
        'New passwords do not match.',
        position: FlashPosition.bottom,
      );
      return;
    }

    if (_newPasswordController.text.length < 6) {
      SnackbarHelper.showError(
        context,
        'Password must be at least 6 characters long.',
        position: FlashPosition.bottom,
      );
      return;
    }

    if (_newPasswordController.text == _currentPasswordController.text) {
      SnackbarHelper.showError(
        context,
        'New password cannot match your current password.',
        position: FlashPosition.bottom,
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _userService.updatePassword(
        _currentPasswordController.text,
        _newPasswordController.text,
        _confirmNewPasswordController.text,
      );
      if (!mounted) return;
      SnackbarHelper.showSuccess(
        context,
        'Password updated successfully!',
        position: FlashPosition.bottom,
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      String errorMessage = e.toString().replaceFirst('Exception: ', '');
      if (errorMessage.contains('wrong-password')) {
        errorMessage = 'Incorrect current password.';
      } else if (errorMessage.contains('weak-password')) {
        errorMessage = 'The new password is too weak.';
      }
      SnackbarHelper.showError(
        context,
        errorMessage,
        position: FlashPosition.bottom,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppHeaderBar(title: 'Change Password'),
          Expanded(
            child: ListView(
              padding: AppDimens.screenInsets,
              children: [
                SettingsGroup(
                  label: 'Update Credentials',
                  padding: const EdgeInsets.all(16),
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const IconTile(
                              icon: FeatherIcons.lock,
                              size: 34,
                              iconSize: 16,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Choose a strong password with at least 6 characters.',
                                style: AppTextStyles.bodySmall,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        CustomPasswordField(
                          controller: _currentPasswordController,
                          labelText: 'Current Password',
                          hintText: 'Enter current password',
                        ),
                        const SizedBox(height: 14),
                        CustomPasswordField(
                          controller: _newPasswordController,
                          labelText: 'New Password',
                          hintText: 'Enter new password',
                        ),
                        const SizedBox(height: 14),
                        CustomPasswordField(
                          controller: _confirmNewPasswordController,
                          labelText: 'Confirm New Password',
                          hintText: 'Confirm new password',
                        ),
                        const SizedBox(height: 22),
                        PrimaryButton(
                          text: 'Update Password',
                          isLoading: _isLoading,
                          onPressed: _isLoading ? null : _handleChangePassword,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
