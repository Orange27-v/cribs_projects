import 'dart:io';

import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/provider/agent_provider.dart';
import 'package:cribs_agents/screens/auth/widgets/area_selection_sheet.dart';
import 'package:cribs_agents/services/auth_service.dart';
import 'package:cribs_agents/utils/error_handler.dart';
import 'package:cribs_agents/utils/snackbar_helper.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/app_network_image.dart';
import 'package:cribs_agents/widgets/status_badge.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flash/flash.dart';
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

/// Allows agents to review identity details and update phone/service area.
class EditProfileScreen extends StatefulWidget {
  final AuthService? authService;

  const EditProfileScreen({super.key, this.authService});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _areaController = TextEditingController();

  late final AuthService _authService;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? AuthService();
    _loadAgentProfile();
    _retrieveLostData();
  }

  void _loadAgentProfile() {
    final agent = context.read<AgentProvider>().agent;
    if (agent != null) {
      _phoneController.text = agent.phone;
      _areaController.text = agent.area ?? '';
    }
  }

  Future<void> _retrieveLostData() async {
    try {
      final response = await ImagePicker().retrieveLostData();
      if (!response.isEmpty && response.file != null) {
        await _cropAndUploadImage(response.file!);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _areaController.dispose();
    super.dispose();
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
    try {
      final pickedFile = await ImagePicker().pickImage(source: source);
      if (pickedFile != null) {
        await _cropAndUploadImage(pickedFile);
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

  Future<void> _cropAndUploadImage(XFile pickedFile) async {
    final croppedFile = await ImageCropper().cropImage(
      sourcePath: pickedFile.path,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Crop Image',
          toolbarColor: AppColors.primary,
          toolbarWidgetColor: AppColors.textInverse,
          initAspectRatio: CropAspectRatioPreset.square,
          lockAspectRatio: true,
        ),
        IOSUiSettings(
          title: 'Crop Image',
          aspectRatioLockEnabled: true,
        ),
      ],
    );

    if (croppedFile == null || !mounted) return;

    setState(() => _isSaving = true);
    try {
      await _authService.updateProfilePicture(File(croppedFile.path));
      if (!mounted) return;
      await context.read<AgentProvider>().fetchAgentProfile();
      if (!mounted) return;
      SnackbarHelper.showSuccess(
        context,
        'Profile picture updated successfully',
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
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<String?> _showAreaSelectionBottomSheet(BuildContext context) async {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        minChildSize: 0.3,
        expand: false,
        builder: (_, scrollController) => AreaSelectionBottomSheetContent(
          scrollController: scrollController,
        ),
      ),
    );
  }

  Future<void> _saveChanges() async {
    FocusScope.of(context).unfocus();
    final agent = context.read<AgentProvider>().agent;
    setState(() => _isSaving = true);

    try {
      await _authService.updateProfile(
        firstName: agent?.firstName ?? '',
        lastName: agent?.lastName ?? '',
        phone: _phoneController.text.trim(),
        area: _areaController.text.trim(),
      );
      if (!mounted) return;
      await context.read<AgentProvider>().fetchAgentProfile();
      if (!mounted) return;
      SnackbarHelper.showSuccess(
        context,
        'Profile updated successfully',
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
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hPad = AppDimens.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppHeaderBar(title: 'Update Account Details'),
      body: Consumer<AgentProvider>(
        builder: (context, agentProvider, _) {
          if (agentProvider.isLoading && agentProvider.agent == null) {
            return const Center(child: CustomLoadingIndicator());
          }

          final agent = agentProvider.agent;

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      CardContainer(
                        padding: const EdgeInsets.all(16),
                        borderRadius:
                            BorderRadius.circular(AppDimens.radiusLarge),
                        child: Column(
                          children: [
                            Stack(
                              children: [
                                Container(
                                  width: 76,
                                  height: 76,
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
                                    width: 76,
                                    height: 76,
                                  ),
                                ),
                                Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: GestureDetector(
                                    onTap: _isSaving
                                        ? null
                                        : _showImagePickerOptions,
                                    child: Container(
                                      padding: const EdgeInsets.all(6),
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
                                        size: 13,
                                        color: AppColors.textInverse,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              agent?.fullName ?? 'Agent',
                              style: AppTextStyles.h3.copyWith(fontSize: 17),
                              textAlign: TextAlign.center,
                            ),
                            if ((agent?.email ?? '').isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                agent!.email,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                            const SizedBox(height: 10),
                            const StatusBadge(
                              text: 'Identity fields locked',
                              color: AppColors.textSecondary,
                              icon: FeatherIcons.lock,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      CardContainer(
                        padding: const EdgeInsets.all(16),
                        borderRadius:
                            BorderRadius.circular(AppDimens.radiusLarge),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'CONTACT & OPERATING AREA',
                              style: AppTextStyles.caption.copyWith(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.7,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 14),
                            CustomTextField(
                              controller: _phoneController,
                              labelText: 'Phone Number',
                              hintText: 'Enter your phone number',
                              keyboardType: TextInputType.phone,
                              prefixIcon: FeatherIcons.phone,
                              enabled: !_isSaving,
                            ),
                            const SizedBox(height: 14),
                            CustomTextField(
                              controller: _areaController,
                              labelText: 'Service Area',
                              hintText: 'Select your operating area',
                              readOnly: true,
                              prefixIcon: FeatherIcons.mapPin,
                              suffixIcon: const Icon(
                                FeatherIcons.chevronDown,
                                size: 18,
                                color: AppColors.textMuted,
                              ),
                              enabled: !_isSaving,
                              onTap: () async {
                                final selectedArea =
                                    await _showAreaSelectionBottomSheet(
                                  context,
                                );
                                if (selectedArea != null && mounted) {
                                  setState(
                                    () => _areaController.text = selectedArea,
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 14),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(
                    top: BorderSide(
                      color: AppColors.border,
                      width: AppDimens.borderWidth,
                    ),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: PrimaryButton(
                    text: 'Save Changes',
                    isLoading: _isSaving,
                    onPressed: _isSaving ? null : _saveChanges,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
