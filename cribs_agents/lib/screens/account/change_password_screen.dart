import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/services/auth_service.dart';
import 'package:cribs_agents/utils/error_handler.dart';
import 'package:cribs_agents/utils/snackbar_helper.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/widgets.dart';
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

  final AuthService _authService = AuthService();
  bool _isLoading = false;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmNewPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleChangePassword() async {
    // 1. Client-side validation
    if (_currentPasswordController.text.isEmpty ||
        _newPasswordController.text.isEmpty ||
        _confirmNewPasswordController.text.isEmpty) {
      SnackbarHelper.showError(context, 'All fields are required.',
          position: FlashPosition.bottom);
      return;
    }

    if (_newPasswordController.text != _confirmNewPasswordController.text) {
      SnackbarHelper.showError(context, 'New passwords do not match.',
          position: FlashPosition.bottom);
      return;
    }

    if (_newPasswordController.text.length < 6) {
      SnackbarHelper.showError(
          context, 'Password must be at least 6 characters long.',
          position: FlashPosition.bottom);
      return;
    }

    if (_newPasswordController.text == _currentPasswordController.text) {
      SnackbarHelper.showError(
          context, 'New password cannot be the same as the current password.',
          position: FlashPosition.bottom);
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // 2. Update password in backend
      await _authService.changePassword(
        currentPassword: _currentPasswordController.text,
        newPassword: _newPasswordController.text,
        confirmPassword: _confirmNewPasswordController.text,
      );

      // 3. Show success and navigate back
      if (!mounted) return;
      SnackbarHelper.showSuccess(context, 'Password updated successfully!',
          position: FlashPosition.bottom);
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      SnackbarHelper.showError(context, ErrorHandler.getErrorMessage(e),
          position: FlashPosition.bottom);
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppHeaderBar(title: 'Change Password'),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: AppDimens.horizontalPadding(context),
          vertical: 16,
        ),
        child: CardContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Update your password',
                style: AppTextStyles.h3.copyWith(fontSize: 18),
              ),
              const SizedBox(height: 20),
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
              _buildChangePasswordButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChangePasswordButton() {
    return PrimaryButton(
      text: 'Change Password',
      isLoading: _isLoading,
      onPressed: _handleChangePassword,
    );
  }
}
