import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/widgets/content_card.dart';
import 'package:cribs_arena/widgets/status_badge.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

class TimePickerWidget extends StatefulWidget {
  final Function(TimeOfDay) onTimeSelected;
  final DateTime? selectedDate;
  final TimeOfDay? initialTime;

  const TimePickerWidget({
    super.key,
    required this.onTimeSelected,
    this.selectedDate,
    this.initialTime,
  });

  @override
  State<TimePickerWidget> createState() => _TimePickerWidgetState();
}

class _TimePickerWidgetState extends State<TimePickerWidget> {
  TimeOfDay? _selectedTime;

  static const List<TimeOfDay> _timeSlots = [
    TimeOfDay(hour: 8, minute: 0),
    TimeOfDay(hour: 9, minute: 0),
    TimeOfDay(hour: 10, minute: 0),
    TimeOfDay(hour: 11, minute: 0),
    TimeOfDay(hour: 12, minute: 0),
    TimeOfDay(hour: 13, minute: 0),
    TimeOfDay(hour: 14, minute: 0),
    TimeOfDay(hour: 15, minute: 0),
    TimeOfDay(hour: 16, minute: 0),
    TimeOfDay(hour: 17, minute: 0),
    TimeOfDay(hour: 18, minute: 0),
  ];

  @override
  void initState() {
    super.initState();
    _selectedTime = widget.initialTime;
  }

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

  @override
  Widget build(BuildContext context) {
    return ContentCard(
      expandChild: true,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                FeatherIcons.clock,
                size: 16,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Choose Inspection Time',
                  style: AppTextStyles.h3.copyWith(fontSize: 15),
                ),
              ),
              if (_selectedTime != null)
                StatusBadge(
                  text: _selectedTime!.format(context),
                  color: AppColors.primary,
                ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 0.5, thickness: 0.5),
          const SizedBox(height: 12),
          Expanded(
            child: GridView.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: AppDimens.gridCrossAxisCount(
                  context,
                  minTileWidth: 145,
                  minColumns: 2,
                  maxColumns: 4,
                ),
                childAspectRatio: (MediaQuery.sizeOf(context).width < 360
                        ? 2.45
                        : 2.85) /
                    MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.3),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemCount: _timeSlots.length,
              itemBuilder: (context, index) {
                final time = _timeSlots[index];
                final isSelected = _selectedTime == time;
                final isDisabled = _isPastSlot(time);

                return Material(
                  color: isDisabled
                      ? AppColors.surfaceSubtle
                      : (isSelected ? AppColors.primary : AppColors.surface),
                  borderRadius: BorderRadius.circular(AppDimens.radius),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppDimens.radius),
                    onTap: isDisabled
                        ? null
                        : () {
                            setState(() => _selectedTime = time);
                            widget.onTimeSelected(time);
                          },
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppDimens.radius),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.border,
                          width: AppDimens.borderWidth,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            FeatherIcons.clock,
                            size: 13,
                            color: isDisabled
                                ? AppColors.textMuted
                                : (isSelected
                                    ? AppColors.textInverse
                                    : AppColors.textSecondary),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            time.format(context),
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: isDisabled
                                  ? AppColors.textMuted
                                  : (isSelected
                                      ? AppColors.textInverse
                                      : AppColors.textPrimary),
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
