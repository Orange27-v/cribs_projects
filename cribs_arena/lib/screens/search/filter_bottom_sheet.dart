import 'package:flutter/material.dart';

import '../../constants.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimens.dart';
import '../../core/constants/app_text_styles.dart';
import '../../widgets/segmented_pill_bar.dart';
import '../../widgets/widgets.dart';

enum TransactionType { buying, renting }

/// Clean Sendalli-style filter bottom sheet preserving exact filter payload keys.
class FilterBottomSheet extends StatefulWidget {
  const FilterBottomSheet({super.key});

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  TransactionType _selectedTransactionType = TransactionType.renting;
  String? _selectedPropertyType;
  String? _selectedPriceRange;
  RangeValues _bedroomCount = const RangeValues(0, 10);
  RangeValues _bathroomCount = const RangeValues(0, 10);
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

  void _resetFilters() {
    setState(() {
      _selectedPropertyType = null;
      _selectedPriceRange = null;
      _selectedFurnishingStatus = null;
      _bedroomCount = const RangeValues(0, 10);
      _bathroomCount = const RangeValues(0, 10);
    });
  }

  @override
  Widget build(BuildContext context) {
    final propertyTypes = _selectedTransactionType == TransactionType.buying
        ? _buyingPropertyTypes
        : _rentingPropertyTypes;
    final priceRanges = _selectedTransactionType == TransactionType.buying
        ? _buyingPriceRanges
        : _rentingPriceRanges;

    return Container(
      width: double.infinity,
      constraints: BoxConstraints(
        minHeight: MediaQuery.of(context).size.height * 0.65,
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      padding: EdgeInsets.fromLTRB(
        AppDimens.screenPaddingH,
        12,
        AppDimens.screenPaddingH,
        MediaQuery.of(context).padding.bottom + 16,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderMedium,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text('Filters', style: AppTextStyles.h2),
              const Spacer(),
              TextButton(
                onPressed: _resetFilters,
                child: Text(
                  'Reset',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded,
                    color: AppColors.textPrimary),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const Divider(height: 0.5, thickness: 0.5),
          const SizedBox(height: 14),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SegmentedPillBar(
                    items: const [
                      SegmentTabItem(
                        label: kRentingText,
                        icon: Icons.vpn_key_outlined,
                      ),
                      SegmentTabItem(
                        label: kBuyingText,
                        icon: Icons.home_work_outlined,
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
                  Text(kPropertyText, style: AppTextStyles.h3),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: propertyTypes.map((type) {
                      return FilterChipWidget(
                        label: type,
                        isSelected: _selectedPropertyType == type,
                        onSelected: (selected) => setState(
                          () => _selectedPropertyType = selected ? type : null,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  Text(kPriceRangeText, style: AppTextStyles.h3),
                  const SizedBox(height: 10),
                  Wrap(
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
                  const SizedBox(height: 20),
                  _RangeFilterSlider(
                    title: kBedroomCountText,
                    values: _bedroomCount,
                    onChanged: (v) => setState(() => _bedroomCount = v),
                  ),
                  const SizedBox(height: 16),
                  _RangeFilterSlider(
                    title: kBathroomCountText,
                    values: _bathroomCount,
                    onChanged: (v) => setState(() => _bathroomCount = v),
                  ),
                  if (_selectedTransactionType == TransactionType.renting) ...[
                    const SizedBox(height: 20),
                    Text(kFurnishingStatusText, style: AppTextStyles.h3),
                    const SizedBox(height: 10),
                    Wrap(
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
                  ],
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          PrimaryButton(
            text: 'Apply Filters',
            onPressed: () {
              final filterData = <String, dynamic>{
                'transactionType':
                    _selectedTransactionType == TransactionType.buying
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
                'furnishingStatus': _selectedFurnishingStatus,
              };
              Navigator.pop(context, filterData);
            },
          ),
        ],
      ),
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
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: AppTextStyles.h3),
            Text(
              '${values.start.round()} – $maxLabel',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: AppColors.primary,
            inactiveTrackColor: AppColors.surfaceSubtle,
            thumbColor: AppColors.primary,
            overlayColor: AppColors.primaryLight,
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
