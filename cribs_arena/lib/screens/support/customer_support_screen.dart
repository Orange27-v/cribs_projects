import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/utils/snackbar_helper.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/settings_kit.dart';
import 'package:cribs_arena/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Complete Customer Support & Help Desk screen matching Sendalli's clean UI.
class CustomerSupportScreen extends StatefulWidget {
  const CustomerSupportScreen({super.key});

  @override
  State<CustomerSupportScreen> createState() => _CustomerSupportScreenState();
}

class _CustomerSupportScreenState extends State<CustomerSupportScreen> {
  static const String _supportEmail = 'support@cribsarena.com';
  static const List<String> _topics = [
    'Inspection & Booking Issue',
    'NIN / BVN Verification Help',
    'Payment & Refund Query',
    'Report Suspicious Listing',
    'General Inquiry',
  ];

  final _formKey = GlobalKey<FormState>();
  final _messageController = TextEditingController();
  String _selectedTopic = _topics.first;
  bool _submitting = false;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _launchEmail({String? subject, String? body}) async {
    final uri = Uri(
      scheme: 'mailto',
      path: _supportEmail,
      queryParameters: {
        if (subject != null) 'subject': subject,
        if (body != null) 'body': body,
      },
    );
    try {
      await launchUrl(uri);
    } catch (_) {
      if (!mounted) return;
      SnackbarHelper.showInfo(
        context,
        'Contact us at $_supportEmail',
      );
    }
  }

  Future<void> _submitTicket() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);

    await _launchEmail(
      subject: '[Cribs Arena] $_selectedTopic',
      body: _messageController.text.trim(),
    );

    if (!mounted) return;
    setState(() => _submitting = false);
    _messageController.clear();
    SnackbarHelper.showSuccess(
      context,
      'Support request prepared for our help desk.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppHeaderBar(title: 'Customer Support'),
          Expanded(
            child: ListView(
              padding: AppDimens.screenInsets,
              children: [
                SettingsGroup(
                  label: 'Direct Channels',
                  children: [
                    SettingsRow(
                      icon: FeatherIcons.mail,
                      title: 'Email Support',
                      subtitle: _supportEmail,
                      onTap: () => _launchEmail(subject: 'Cribs Arena Support'),
                    ),
                    SettingsRow(
                      icon: FeatherIcons.copy,
                      title: 'Copy Support Email',
                      subtitle: 'Copy $_supportEmail to clipboard',
                      accent: AppColors.primaryAccent,
                      onTap: () {
                        Clipboard.setData(
                          const ClipboardData(text: _supportEmail),
                        );
                        SnackbarHelper.showSuccess(
                          context,
                          'Support email copied',
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SettingsGroup(
                  label: 'Send a Message',
                  padding: const EdgeInsets.all(14),
                  children: [
                    Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('Topic', style: AppTextStyles.caption),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            initialValue: _selectedTopic,
                            isExpanded: true,
                            items: _topics
                                .map((t) => DropdownMenuItem(
                                      value: t,
                                      child: Text(
                                        t,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setState(() => _selectedTopic = v);
                            },
                          ),
                          const SizedBox(height: 14),
                          Text('How can we help?', style: AppTextStyles.caption),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _messageController,
                            maxLines: 4,
                            style: AppTextStyles.bodyLarge,
                            decoration: const InputDecoration(
                              hintText:
                                  'Describe your question, booking reference, or issue...',
                            ),
                            validator: (v) {
                              if (v == null || v.trim().length < 10) {
                                return 'Please enter at least 10 characters.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          PrimaryButton(
                            text: 'Contact Support Desk',
                            icon: const Icon(
                              FeatherIcons.send,
                              size: 16,
                              color: AppColors.textInverse,
                            ),
                            isLoading: _submitting,
                            onPressed: _submitting ? null : _submitTicket,
                          ),
                        ],
                      ),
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
