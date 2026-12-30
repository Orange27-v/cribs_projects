import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/core/navigation/app_navigator.dart';
import 'package:cribs_arena/screens/support/customer_support_screen.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/content_card.dart';
import 'package:cribs_arena/widgets/settings_kit.dart';
import 'package:cribs_arena/widgets/state_views.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

class _FaqEntry {
  final String category;
  final String question;
  final String answer;

  const _FaqEntry({
    required this.category,
    required this.question,
    required this.answer,
  });
}

/// Complete searchable FAQ screen modeled on Sendalli's grouped Settings aesthetic.
class HelpFaqScreen extends StatefulWidget {
  const HelpFaqScreen({super.key});

  @override
  State<HelpFaqScreen> createState() => _HelpFaqScreenState();
}

class _HelpFaqScreenState extends State<HelpFaqScreen> {
  String _query = '';

  static const List<_FaqEntry> _faqs = [
    _FaqEntry(
      category: 'Verification',
      question: 'Why should I verify my NIN and BVN?',
      answer:
          'Completing NIN and BVN verification confirms your identity, unlocks instant inspection scheduling, and signals trust to property agents.',
    ),
    _FaqEntry(
      category: 'Verification',
      question: 'Is my NIN or BVN stored or shared publicly?',
      answer:
          'No. Your identification details are encrypted and used strictly for identity confirmation — agents only see your verified badge.',
    ),
    _FaqEntry(
      category: 'Inspections',
      question: 'How do property inspection bookings work?',
      answer:
          'Open any property listing, tap Book Inspection, choose a date and time slot, and confirm payment. Track or reschedule anytime under My Schedule.',
    ),
    _FaqEntry(
      category: 'Inspections',
      question: 'Can I reschedule or cancel a scheduled inspection?',
      answer:
          'Yes. Open My Schedule, expand your booking card, and choose Reschedule or Cancel before the inspection time.',
    ),
    _FaqEntry(
      category: 'Chat & Agents',
      question: 'How do I chat with a verified agent?',
      answer:
          'Tap any agent marker on the Explore Map, open an agent profile card, or tap the message icon inside Property Details.',
    ),
    _FaqEntry(
      category: 'Safety',
      question: 'What if an agent asks for extra fees outside the app?',
      answer:
          'Never send unverified off-platform inspection charges. Use the Report Agent option inside chat or reach our Customer Support desk immediately.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? _faqs
        : _faqs
            .where((f) =>
                f.question.toLowerCase().contains(q) ||
                f.answer.toLowerCase().contains(q) ||
                f.category.toLowerCase().contains(q))
            .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppHeaderBar(title: 'Help & FAQ'),
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(
              AppDimens.screenPaddingH,
              10,
              AppDimens.screenPaddingH,
              12,
            ),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              style: AppTextStyles.bodyLarge,
              decoration: const InputDecoration(
                hintText: 'Search common questions...',
                prefixIcon: Icon(FeatherIcons.search, size: 18),
              ),
            ),
          ),
          const Divider(height: 0.5, thickness: 0.5),
          Expanded(
            child: filtered.isEmpty
                ? EmptyStateView(
                    icon: FeatherIcons.helpCircle,
                    title: 'No matching answers',
                    subtitle:
                        'Need help with something specific? Reach out to our support team.',
                    actionLabel: 'Contact Support',
                    onAction: () => AppNavigator.push(
                      context,
                      const CustomerSupportScreen(),
                    ),
                  )
                : ListView(
                    padding: AppDimens.screenInsets,
                    children: [
                      SettingsGroup(
                        label: 'Frequently Asked Questions',
                        children: filtered
                            .map(
                              (faq) => Theme(
                                data: Theme.of(context)
                                    .copyWith(dividerColor: Colors.transparent),
                                child: ExpansionTile(
                                  tilePadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 4,
                                  ),
                                  leading: const IconTile(
                                    icon: FeatherIcons.helpCircle,
                                  ),
                                  title: Text(
                                    faq.question,
                                    style: AppTextStyles.bodyLarge.copyWith(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    faq.category,
                                    style: AppTextStyles.caption,
                                  ),
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        0,
                                        16,
                                        14,
                                      ),
                                      child: Text(
                                        faq.answer,
                                        style: AppTextStyles.bodyMedium.copyWith(
                                          height: 1.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 18),
                      ContentCard(
                        child: Row(
                          children: [
                            const IconTile(
                              icon: FeatherIcons.headphones,
                              tone: AppColors.primary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Still need help?',
                                    style: AppTextStyles.h3.copyWith(fontSize: 15),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Message our support desk directly.',
                                    style: AppTextStyles.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            FilledButton(
                              onPressed: () => AppNavigator.push(
                                context,
                                const CustomerSupportScreen(),
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppDimens.radiusPill,
                                  ),
                                ),
                              ),
                              child: const Text('Contact'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
