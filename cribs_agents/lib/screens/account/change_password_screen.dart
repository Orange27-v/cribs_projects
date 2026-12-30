import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/services/auth_service.dart';
import 'package:cribs_agents/utils/error_handler.dart';
import 'package:cribs_agents/utils/snackbar_helper.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/settings_kit.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flash/flash.dart';
import 'package:flutter/material.dart';

class ChangePasswordScreen extends StatefulWidget {
  final AuthService? authService;

  const ChangePasswordScreen({super.key, this.authService});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final TextEditingController _currentPasswordController =
      TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmNewPasswordController =
      TextEditingController();

  late final AuthService _authService;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? AuthService();
  }

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmNewPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleChangePassword() async {
    FocusScope.of(context).unfocus();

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
        'New password cannot be the same as the current password.',
        position: FlashPosition.bottom,
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _authService.changePassword(
        currentPassword: _currentPasswordController.text,
        newPassword: _newPasswordController.text,
        confirmPassword: _confirmNewPasswordController.text,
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
      SnackbarHelper.showError(
        context,
        ErrorHandler.getErrorMessage(e),
        position: FlashPosition.bottom,
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hPad = AppDimens.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppHeaderBar(title: 'Change Password'),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 24),
          child: CardContainer(
            padding: const EdgeInsets.all(16),
            borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const IconTile(icon: FeatherIcons.lock),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Update your password',
                            style: AppTextStyles.h3.copyWith(fontSize: 16.5),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Use at least 6 characters for stronger security.',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                CustomPasswordField(
                  controller: _currentPasswordController,
                  labelText: 'Current Password',
                  hintText: 'Enter your current password',
                ),
                const SizedBox(height: 14),
                CustomPasswordField(
                  controller: _newPasswordController,
                  labelText: 'New Password',
                  hintText: 'Enter your new password',
                ),
                const SizedBox(height: 14),
                CustomPasswordField(
                  controller: _confirmNewPasswordController,
                  labelText: 'Confirm New Password',
                  hintText: 'Confirm your new password',
                ),
                const SizedBox(height: 22),
                PrimaryButton(
                  text: 'Change Password',
                  isLoading: _isLoading,
                  onPressed: _isLoading ? null : _handleChangePassword,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
