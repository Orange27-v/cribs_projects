import 'dart:io';

import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/utils/snackbar_helper.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/content_card.dart';
import 'package:cribs_arena/widgets/settings_kit.dart';
import 'package:cribs_arena/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class AddressVerificationScreen extends StatefulWidget {
  const AddressVerificationScreen({super.key});

  @override
  State<AddressVerificationScreen> createState() =>
      _AddressVerificationScreenState();
}

class _AddressVerificationScreenState extends State<AddressVerificationScreen> {
  static const List<String> _billTypes = [
    'Electricity (NEPA / PHCN)',
    'Water Utility Bill',
    'Waste / LAWMA Receipt',
    'Tenancy Agreement',
  ];

  String _selectedBillType = _billTypes.first;
  File? _selectedImage;

  Future<void> _pickDocument(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(source: source);
      if (file != null && mounted) {
        setState(() => _selectedImage = File(file.path));
      }
    } catch (_) {
      if (mounted) {
        SnackbarHelper.showError(context, 'Unable to access image picker');
      }
    }
  }

  void _submit() {
    if (_selectedImage == null) {
      SnackbarHelper.showError(
        context,
        'Please select or capture a clear photo of your utility bill.',
      );
      return;
    }
    SnackbarHelper.showSuccess(
      context,
      '$_selectedBillType submitted for address verification review.',
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppHeaderBar(title: 'Address Verification'),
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
                        FeatherIcons.info,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Upload a utility bill issued within the last 3 months. Confirmation typically takes 2–3 working days.',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.primaryDark,
                            height: 1.45,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                SettingsGroup(
                  label: 'Document Type',
                  padding: const EdgeInsets.all(14),
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: _selectedBillType,
                      isExpanded: true,
                      items: _billTypes
                          .map((t) => DropdownMenuItem(
                                value: t,
                                child: Text(t, overflow: TextOverflow.ellipsis),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedBillType = v);
                      },
                      decoration: const InputDecoration(
                        prefixIcon: Icon(FeatherIcons.fileText, size: 18),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SettingsGroup(
                  label: 'Upload Document Photo',
                  padding: const EdgeInsets.all(14),
                  children: [
                    Column(
                      children: [
                        Container(
                          height: AppDimens.mediaHeight(
                            context,
                            fraction: 0.23,
                            minHeight: 160,
                            maxHeight: 240,
                          ),
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSubtle,
                            borderRadius:
                                BorderRadius.circular(AppDimens.radius),
                            border: Border.all(
                              color: AppColors.border,
                              width: AppDimens.borderWidth,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: _selectedImage != null
                              ? Image.file(_selectedImage!, fit: BoxFit.cover)
                              : Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const IconTile(
                                      icon: FeatherIcons.uploadCloud,
                                      size: 46,
                                      iconSize: 22,
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'Tap below to upload utility bill',
                                      style: AppTextStyles.bodyMedium,
                                    ),
                                  ],
                                ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () =>
                                    _pickDocument(ImageSource.gallery),
                                icon: const Icon(FeatherIcons.image, size: 16),
                                label: const Text('Gallery'),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 44),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppDimens.radiusPill,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () =>
                                    _pickDocument(ImageSource.camera),
                                icon: const Icon(FeatherIcons.camera, size: 16),
                                label: const Text('Camera'),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 44),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppDimens.radiusPill,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                  text: 'Submit Address Document',
                  icon: const Icon(
                    FeatherIcons.checkCircle,
                    size: 16,
                    color: AppColors.textInverse,
                  ),
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
