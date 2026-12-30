import 'dart:math' as math;

import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

import '../../constants.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimens.dart';
import '../../core/constants/app_text_styles.dart';
import '../../widgets/segmented_pill_bar.dart';
import '../../widgets/widgets.dart';

enum TransactionType { buying, renting }

/// Clean Sendalli-style filter bottom sheet preserving exact filter payload keys
/// and optional pre-population via [initialFilters].
class FilterBottomSheet extends StatefulWidget {
  final Map<String, dynamic>? initialFilters;

  const FilterBottomSheet({super.key, this.initialFilters});

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  late TransactionType _selectedTransactionType;
  String? _selectedPropertyType;
  String? _selectedPriceRange;
  late RangeValues _bedroomCount;
  late RangeValues _bathroomCount;
  String? _selectedFurnishingStatus;

  static const List<String> _buyingPropertyTypes = [
    'Apartment',
    'House',
    'Land',
    'Commercial Space',
  ];

  static const List<String> _rentingPropertyTypes = [
    'Apartment',
    'House',
    'Studio',
    'Commercial Space',
  ];

  static const List<String> _buyingPriceRanges = [
    'Under 50M',
    '50M - 500M',
    '500M - 5B',
    '5B+',
    'Negotiable',
  ];

  static const List<String> _rentingPriceRanges = [
    'Under 50K/month',
    '50K - 250K/month',
    '250K - 750K/month',
    '750K+/month',
    'Negotiable',
  ];

  static const List<String> _furnishingOptions = [
    'Unfurnished',
    'Semi-furnished',
    'Fully-furnished',
  ];

  @override
  void initState() {
    super.initState();
    final initial = widget.initialFilters;
    _selectedTransactionType = initial?['transactionType'] == 'For Sale'
        ? TransactionType.buying
        : TransactionType.renting;
    _selectedPropertyType = initial?['propertyType'] as String?;
    _selectedPriceRange = initial?['priceRange'] as String?;
    _selectedFurnishingStatus = initial?['furnishingStatus'] as String?;

    final bedMin = ((initial?['bedroomMin'] as int?) ?? 0).toDouble();
    final bedMax =
        ((initial?['bedroomMax'] as int?) ?? kMaxSliderValue.toInt())
            .toDouble()
            .clamp(bedMin, kMaxSliderValue);
    _bedroomCount = RangeValues(bedMin, bedMax);

    final bathMin = ((initial?['bathroomMin'] as int?) ?? 0).toDouble();
    final bathMax =
        ((initial?['bathroomMax'] as int?) ?? kMaxSliderValue.toInt())
            .toDouble()
            .clamp(bathMin, kMaxSliderValue);
    _bathroomCount = RangeValues(bathMin, bathMax);
  }

  int get _activeFilterCount {
    int count = 0;
    if (_selectedPropertyType != null) count++;
    if (_selectedPriceRange != null) count++;
    if (_bedroomCount.start.round() > 0 ||
        _bedroomCount.end.round() < kMaxSliderValue.round()) {
      count++;
    }
    if (_bathroomCount.start.round() > 0 ||
        _bathroomCount.end.round() < kMaxSliderValue.round()) {
      count++;
    }
    if (_selectedTransactionType == TransactionType.renting &&
        _selectedFurnishingStatus != null) {
      count++;
    }
    return count;
  }

  void _resetFilters() {
    setState(() {
      _selectedPropertyType = null;
      _selectedPriceRange = null;
      _selectedFurnishingStatus = null;
      _bedroomCount = const RangeValues(0, 10);
      _bathroomCount = const RangeValues(0, 10);
    });
  }

  void _applyFilters() {
    final filterData = <String, dynamic>{
      'transactionType': _selectedTransactionType == TransactionType.buying
          ? 'For Sale'
          : 'For Rent',
      'propertyType': _selectedPropertyType,
      'priceRange': _selectedPriceRange,
      'bedroomMin': _bedroomCount.start.round(),
      'bedroomMax': _bedroomCount.end.round() == kMaxSliderValue
          ? null
          : _bedroomCount.end.round(),
      'bathroomMin': _bathroomCount.start.round(),
      'bathroomMax': _bathroomCount.end.round() == kMaxSliderValue
          ? null
          : _bathroomCount.end.round(),
      'furnishingStatus': _selectedTransactionType == TransactionType.renting
          ? _selectedFurnishingStatus
          : null,
    };
    Navigator.pop(context, filterData);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final propertyTypes = _selectedTransactionType == TransactionType.buying
        ? _buyingPropertyTypes
        : _rentingPropertyTypes;
    final priceRanges = _selectedTransactionType == TransactionType.buying
        ? _buyingPriceRanges
        : _rentingPriceRanges;
    final activeCount = _activeFilterCount;

    return Container(
      width: double.infinity,
      constraints: BoxConstraints(
        minHeight: media.size.height * 0.62,
        maxHeight: media.size.height * 0.9,
      ),
      padding: EdgeInsets.fromLTRB(
        AppDimens.horizontalPadding(context),
        10,
        AppDimens.horizontalPadding(context),
        math.max(media.padding.bottom, 12) + 8,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderMedium,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text('Filters', style: AppTextStyles.h2),
              if (activeCount > 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                  ),
                  child: Text(
                    '$activeCount',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              TextButton(
                onPressed: activeCount > 0 ? _resetFilters : null,
                child: Text(
                  'Reset',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: activeCount > 0
                        ? AppColors.primary
                        : AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(
                  FeatherIcons.x,
                  size: 20,
                  color: AppColors.textPrimary,
                ),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const Divider(height: 0.5, thickness: 0.5),
          const SizedBox(height: 14),
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SegmentedPillBar(
                    items: const [
                      SegmentTabItem(
                        label: kRentingText,
                        icon: FeatherIcons.key,
                      ),
                      SegmentTabItem(
                        label: kBuyingText,
                        icon: FeatherIcons.home,
                      ),
                    ],
                    selectedIndex:
                        _selectedTransactionType == TransactionType.renting
                            ? 0
                            : 1,
                    onChanged: (i) {
                      setState(() {
                        _selectedTransactionType = i == 0
                            ? TransactionType.renting
                            : TransactionType.buying;
                        _resetFilters();
                      });
                    },
                  ),
                  const SizedBox(height: 20),
                  _FilterSection(
                    title: kPropertyText,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: propertyTypes.map((type) {
                        return FilterChipWidget(
                          label: type,
                          isSelected: _selectedPropertyType == type,
                          onSelected: (selected) => setState(
                            () =>
                                _selectedPropertyType = selected ? type : null,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 20),
                  _FilterSection(
                    title: kPriceRangeText,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: priceRanges.map((range) {
                        return FilterChipWidget(
                          label: range,
                          isSelected: _selectedPriceRange == range,
                          onSelected: (selected) => setState(
                            () => _selectedPriceRange = selected ? range : null,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(AppDimens.radius),
                      border: Border.all(
                        color: AppColors.border,
                        width: AppDimens.borderWidth,
                      ),
                    ),
                    child: Column(
                      children: [
                        _RangeFilterSlider(
                          title: kBedroomCountText,
                          values: _bedroomCount,
                          onChanged: (v) => setState(() => _bedroomCount = v),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Divider(height: 0.5, thickness: 0.5),
                        ),
                        _RangeFilterSlider(
                          title: kBathroomCountText,
                          values: _bathroomCount,
                          onChanged: (v) => setState(() => _bathroomCount = v),
                        ),
                      ],
                    ),
                  ),
                  if (_selectedTransactionType == TransactionType.renting) ...[
                    const SizedBox(height: 20),
                    _FilterSection(
                      title: kFurnishingStatusText,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _furnishingOptions.map((status) {
                          return FilterChipWidget(
                            label: status,
                            isSelected: _selectedFurnishingStatus == status,
                            onSelected: (selected) => setState(
                              () => _selectedFurnishingStatus =
                                  selected ? status : null,
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          PrimaryButton(
            text: 'Apply Filters',
            onPressed: _applyFilters,
          ),
        ],
      ),
    );
  }
}

class _FilterSection extends StatelessWidget {
  final String title;
  final Widget child;

  const _FilterSection({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: AppTextStyles.h3),
        const SizedBox(height: 10),
        child,
      ],
    );
  }
}

class _RangeFilterSlider extends StatelessWidget {
  final String title;
  final RangeValues values;
  final ValueChanged<RangeValues> onChanged;

  const _RangeFilterSlider({
    required this.title,
    required this.values,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final maxLabel = values.end.round() == kMaxSliderValue
        ? '${kMaxSliderValue.toInt()}+'
        : '${values.end.round()}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: AppTextStyles.h3,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(AppDimens.radiusPill),
              ),
              child: Text(
                '${values.start.round()} – $maxLabel',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: AppColors.primary,
            inactiveTrackColor: AppColors.borderMedium,
            thumbColor: AppColors.primary,
            overlayColor: AppColors.primaryLight,
            trackHeight: 3,
          ),
          child: RangeSlider(
            values: values,
            min: 0,
            max: kMaxSliderValue,
            divisions: kMaxSliderValue.toInt(),
            onChanged: onChanged,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(kZeroText, style: AppTextStyles.caption),
              Text(kFiveText, style: AppTextStyles.caption),
              Text(kTenPlusText, style: AppTextStyles.caption),
            ],
          ),
        ),
      ],
    );
  }
}

class FilterChipWidget extends StatelessWidget {
  final String label;
  final bool isSelected;
  final ValueChanged<bool> onSelected;

  const FilterChipWidget({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: onSelected,
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.surface,
      showCheckmark: false,
      labelStyle: AppTextStyles.bodyMedium.copyWith(
        fontSize: 12.5,
        color: isSelected ? AppColors.textInverse : AppColors.textPrimary,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
      ),
      side: BorderSide(
        color: isSelected ? AppColors.primary : AppColors.border,
        width: AppDimens.borderWidth,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.radiusPill),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    );
  }
}
