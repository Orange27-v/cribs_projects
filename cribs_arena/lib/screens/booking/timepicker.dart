import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/widgets/content_card.dart';
import 'package:cribs_arena/widgets/status_badge.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class _SlotPeriod {
  final String label;
  final IconData icon;
  final List<TimeOfDay> slots;

  const _SlotPeriod({
    required this.label,
    required this.icon,
    required this.slots,
  });
}

/// Redesigned inspection time selector grouped by period of day with
/// past-slot protection, empty-today recovery, and adaptive responsive layout.
class TimePickerWidget extends StatefulWidget {
  final ValueChanged<TimeOfDay> onTimeSelected;
  final DateTime? selectedDate;
  final TimeOfDay? initialTime;
  final VoidCallback? onChangeDate;

  const TimePickerWidget({
    super.key,
    required this.onTimeSelected,
    this.selectedDate,
    this.initialTime,
    this.onChangeDate,
  });

  @override
  State<TimePickerWidget> createState() => _TimePickerWidgetState();
}

class _TimePickerWidgetState extends State<TimePickerWidget> {
  TimeOfDay? _selectedTime;

  static const List<_SlotPeriod> _periods = [
    _SlotPeriod(
      label: 'Morning',
      icon: FeatherIcons.sunrise,
      slots: [
        TimeOfDay(hour: 8, minute: 0),
        TimeOfDay(hour: 9, minute: 0),
        TimeOfDay(hour: 10, minute: 0),
        TimeOfDay(hour: 11, minute: 0),
      ],
    ),
    _SlotPeriod(
      label: 'Afternoon',
      icon: FeatherIcons.sun,
      slots: [
        TimeOfDay(hour: 12, minute: 0),
        TimeOfDay(hour: 13, minute: 0),
        TimeOfDay(hour: 14, minute: 0),
        TimeOfDay(hour: 15, minute: 0),
        TimeOfDay(hour: 16, minute: 0),
      ],
    ),
    _SlotPeriod(
      label: 'Evening',
      icon: FeatherIcons.sunset,
      slots: [
        TimeOfDay(hour: 17, minute: 0),
        TimeOfDay(hour: 18, minute: 0),
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _selectedTime =
        _isValidSlot(widget.initialTime) ? widget.initialTime : null;
  }

  @override
  void didUpdateWidget(covariant TimePickerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTime != widget.initialTime) {
      _selectedTime =
          _isValidSlot(widget.initialTime) ? widget.initialTime : null;
    } else if (oldWidget.selectedDate != widget.selectedDate &&
        !_isValidSlot(_selectedTime)) {
      _selectedTime = null;
    }
  }

  bool _isValidSlot(TimeOfDay? slot) => slot != null && !_isPastSlot(slot);

  bool _isPastSlot(TimeOfDay slot) {
    final targetDate = widget.selectedDate;
    if (targetDate == null) return false;
    final now = DateTime.now();
    final isToday = targetDate.year == now.year &&
        targetDate.month == now.month &&
        targetDate.day == now.day;
    if (!isToday) return false;
    return slot.hour < now.hour ||
        (slot.hour == now.hour && slot.minute <= now.minute);
  }

  int _countAvailableSlots() {
    int count = 0;
    for (final period in _periods) {
      for (final slot in period.slots) {
        if (!_isPastSlot(slot)) count++;
      }
    }
    return count;
  }

  void _selectSlot(TimeOfDay slot) {
    setState(() => _selectedTime = slot);
    widget.onTimeSelected(slot);
  }

  @override
  Widget build(BuildContext context) {
    final availableCount = _countAvailableSlots();
    final targetDate = widget.selectedDate;
    final dateLabel = targetDate != null
        ? DateFormat('EEE, MMM d').format(targetDate)
        : 'Flexible date';

    return ContentCard(
      expandChild: true,
      padding: EdgeInsets.all(AppDimens.horizontalPadding(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  FeatherIcons.clock,
                  size: 16,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Choose Inspection Time',
                      style: AppTextStyles.h3.copyWith(fontSize: 15),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '$dateLabel • $availableCount ${availableCount == 1 ? 'slot' : 'slots'} open',
                      style: AppTextStyles.caption.copyWith(
                        color: availableCount > 0
                            ? AppColors.textSecondary
                            : AppColors.danger,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (_selectedTime != null) ...[
                const SizedBox(width: 8),
                StatusBadge(
                  text: _selectedTime!.format(context),
                  color: AppColors.primaryDark,
                  backgroundColor: AppColors.primaryLight,
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 0.5, thickness: 0.5),
          const SizedBox(height: 12),
          Expanded(
            child: availableCount == 0
                ? _EmptySlotsTodayView(onChangeDate: widget.onChangeDate)
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final cols = AppDimens.columnsForWidth(
                        constraints.maxWidth,
                        minTileWidth: 112,
                        minColumns: 2,
                        maxColumns: 4,
                      );
                      const spacing = 10.0;
                      final tileWidth =
                          (constraints.maxWidth - (spacing * (cols - 1))) /
                              cols;

                      return SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (int i = 0; i < _periods.length; i++) ...[
                              if (i > 0) const SizedBox(height: 16),
                              _PeriodHeader(period: _periods[i]),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: spacing,
                                runSpacing: spacing,
                                children: _periods[i].slots.map((slot) {
                                  final isSelected = _selectedTime == slot;
                                  final isDisabled = _isPastSlot(slot);
                                  return SizedBox(
                                    width: tileWidth,
                                    child: _TimeSlotChip(
                                      label: slot.format(context),
                                      isSelected: isSelected,
                                      isDisabled: isDisabled,
                                      onTap: isDisabled
                                          ? null
                                          : () => _selectSlot(slot),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                            const SizedBox(height: 8),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(AppDimens.radius),
              border: Border.all(
                color: AppColors.border,
                width: AppDimens.borderWidth,
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  FeatherIcons.info,
                  size: 14,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'All inspections are scheduled in local agent time.',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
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

class _PeriodHeader extends StatelessWidget {
  final _SlotPeriod period;

  const _PeriodHeader({required this.period});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(period.icon, size: 13, color: AppColors.textMuted),
        const SizedBox(width: 6),
        Text(
          period.label,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.textSecondary,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
      ],
    );
  }
}

class _TimeSlotChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final bool isDisabled;
  final VoidCallback? onTap;

  const _TimeSlotChip({
    required this.label,
    required this.isSelected,
    required this.isDisabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isDisabled
        ? AppColors.surfaceSubtle
        : (isSelected ? AppColors.primary : AppColors.surface);
    final borderColor = isDisabled
        ? AppColors.border
        : (isSelected ? AppColors.primary : AppColors.borderMedium);
    final textColor = isDisabled
        ? AppColors.textMuted
        : (isSelected ? AppColors.textInverse : AppColors.textPrimary);

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(AppDimens.radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimens.radius),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimens.radius),
            border: Border.all(
              color: borderColor,
              width: isSelected ? AppDimens.borderWidthMedium : AppDimens.borderWidth,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isSelected) ...[
                const Icon(
                  FeatherIcons.check,
                  size: 13,
                  color: AppColors.textInverse,
                ),
                const SizedBox(width: 5),
              ],
              Flexible(
                child: Text(
                  label,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: textColor,
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    decoration:
                        isDisabled ? TextDecoration.lineThrough : null,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptySlotsTodayView extends StatelessWidget {
  final VoidCallback? onChangeDate;

  const _EmptySlotsTodayView({this.onChangeDate});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.border,
                  width: AppDimens.borderWidth,
                ),
              ),
              child: const Icon(
                FeatherIcons.calendar,
                size: 22,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'No remaining slots today',
              style: AppTextStyles.h3.copyWith(fontSize: 15),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              'Pick another date to view available morning, afternoon, or evening times.',
              style: AppTextStyles.bodySmall,
              textAlign: TextAlign.center,
            ),
            if (onChangeDate != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onChangeDate,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryDark,
                  minimumSize: Size.zero,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                  ),
                ),
                icon: const Icon(FeatherIcons.chevronLeft, size: 15),
                label: const Text('Choose Another Date'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
