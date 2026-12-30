import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/utils/snackbar_helper.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/segmented_pill_bar.dart';
import 'package:cribs_arena/widgets/settings_kit.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persisted discovery & alert defaults modeled after Sendalli's Settings layout.
class SearchPreferencesScreen extends StatefulWidget {
  const SearchPreferencesScreen({super.key});

  @override
  State<SearchPreferencesScreen> createState() =>
      _SearchPreferencesScreenState();
}

class _SearchPreferencesScreenState extends State<SearchPreferencesScreen> {
  static const _kListingTypeKey = 'pref_listing_type';
  static const _kPropertyTypeKey = 'pref_property_type';
  static const _kBudgetRangeKey = 'pref_budget_range';
  static const _kVerifiedOnlyKey = 'pref_verified_only';
  static const _kPriceAlertsKey = 'pref_price_alerts';

  static const List<String> _listingModes = ['All', 'For Rent', 'For Sale'];
  static const List<String> _propertyTypes = [
    'Any',
    'Apartment',
    'Duplex',
    'House',
    'Studio',
    'Land',
    'Commercial Space',
  ];
  static const List<String> _budgetPresets = [
    'Flexible / Any',
    'Under ₦1M / yr',
    '₦1M – ₦5M / yr',
    '₦5M – ₦50M',
    '₦50M+',
  ];

  int _listingModeIndex = 0;
  String _propertyType = 'Any';
  String _budgetRange = 'Flexible / Any';
  bool _verifiedOnly = false;
  bool _priceAlerts = true;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _listingModeIndex = prefs.getInt(_kListingTypeKey) ?? 0;
        _propertyType = prefs.getString(_kPropertyTypeKey) ?? 'Any';
        _budgetRange =
            prefs.getString(_kBudgetRangeKey) ?? 'Flexible / Any';
        _verifiedOnly = prefs.getBool(_kVerifiedOnlyKey) ?? false;
        _priceAlerts = prefs.getBool(_kPriceAlertsKey) ?? true;
      });
    } catch (_) {
      // Defaults remain active cleanly.
    }
  }

  Future<void> _saveInt(String key, int value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(key, value);
    } catch (_) {}
  }

  Future<void> _saveString(String key, String value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, value);
    } catch (_) {}
  }

  Future<void> _saveBool(String key, bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(key, value);
    } catch (_) {}
  }

  Future<void> _resetDefaults() async {
    setState(() {
      _listingModeIndex = 0;
      _propertyType = 'Any';
      _budgetRange = 'Flexible / Any';
      _verifiedOnly = false;
      _priceAlerts = true;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kListingTypeKey);
      await prefs.remove(_kPropertyTypeKey);
      await prefs.remove(_kBudgetRangeKey);
      await prefs.remove(_kVerifiedOnlyKey);
      await prefs.remove(_kPriceAlertsKey);
    } catch (_) {}
    if (mounted) {
      SnackbarHelper.showSuccess(context, 'Search preferences reset to defaults');
    }
  }

  void _pickOption({
    required String title,
    required List<String> options,
    required String current,
    required ValueChanged<String> onSelected,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.h3),
              const SizedBox(height: 12),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: options.map((opt) {
                    final selected = opt == current;
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      leading: Icon(
                        selected
                            ? FeatherIcons.checkCircle
                            : FeatherIcons.circle,
                        size: 18,
                        color: selected
                            ? AppColors.primary
                            : AppColors.textMuted,
                      ),
                      title: Text(
                        opt,
                        style: AppTextStyles.bodyLarge.copyWith(
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                      onTap: () {
                        onSelected(opt);
                        Navigator.pop(ctx);
                      },
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          AppHeaderBar(
            title: 'Search Preferences',
            actions: [
              TextButton(
                onPressed: _resetDefaults,
                child: Text(
                  'Reset',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          Expanded(
            child: ListView(
              padding: AppDimens.screenInsets,
              children: [
                SettingsGroup(
                  label: 'Default Listing Mode',
                  padding: const EdgeInsets.all(12),
                  children: [
                    SegmentedPillBar(
                      items: _listingModes
                          .map((m) => SegmentTabItem(label: m))
                          .toList(),
                      selectedIndex: _listingModeIndex,
                      onChanged: (idx) {
                        setState(() => _listingModeIndex = idx);
                        _saveInt(_kListingTypeKey, idx);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SettingsGroup(
                  label: 'Property & Budget Filters',
                  children: [
                    SettingsRow(
                      icon: FeatherIcons.home,
                      title: 'Preferred Property Type',
                      value: _propertyType,
                      onTap: () => _pickOption(
                        title: 'Preferred Property Type',
                        options: _propertyTypes,
                        current: _propertyType,
                        onSelected: (v) {
                          setState(() => _propertyType = v);
                          _saveString(_kPropertyTypeKey, v);
                        },
                      ),
                    ),
                    SettingsRow(
                      icon: FeatherIcons.sliders,
                      title: 'Target Budget Range',
                      value: _budgetRange,
                      accent: AppColors.primaryAccent,
                      onTap: () => _pickOption(
                        title: 'Target Budget Range',
                        options: _budgetPresets,
                        current: _budgetRange,
                        onSelected: (v) {
                          setState(() => _budgetRange = v);
                          _saveString(_kBudgetRangeKey, v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SettingsGroup(
                  label: 'Feed & Discovery Behavior',
                  children: [
                    SettingsSwitchRow(
                      icon: FeatherIcons.shield,
                      title: 'Verified Agents Only',
                      description:
                          'Prioritize NIN & BVN verified agents in search results',
                      accent: AppColors.success,
                      value: _verifiedOnly,
                      onChanged: (v) {
                        setState(() => _verifiedOnly = v);
                        _saveBool(_kVerifiedOnlyKey, v);
                      },
                    ),
                    SettingsSwitchRow(
                      icon: FeatherIcons.bell,
                      title: 'Saved Search Alerts',
                      description:
                          'Notify when matching listings or price drops go live',
                      value: _priceAlerts,
                      onChanged: (v) {
                        setState(() => _priceAlerts = v);
                        _saveBool(_kPriceAlertsKey, v);
                      },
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
