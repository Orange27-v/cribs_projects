import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/widgets/content_card.dart';
import 'package:cribs_arena/widgets/status_badge.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

class CalendarWidget extends StatefulWidget {
  final Function(DateTime) onDateSelected;
  final DateTime? initialDate;

  const CalendarWidget({
    super.key,
    required this.onDateSelected,
    this.initialDate,
  });

  @override
  State<CalendarWidget> createState() => _CalendarWidgetState();
}

class _CalendarWidgetState extends State<CalendarWidget> {
  late DateTime _focusedDay;
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    _selectedDay = widget.initialDate;
    _focusedDay = widget.initialDate ?? DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallDevice = screenHeight < 700;

    return ContentCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                FeatherIcons.calendar,
                size: 16,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Choose Inspection Date',
                  style: AppTextStyles.h3.copyWith(fontSize: 15),
                ),
              ),
              if (_selectedDay != null)
                StatusBadge(
                  text: DateFormat('EEE, MMM d').format(_selectedDay!),
                  color: AppColors.primary,
                ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 0.5, thickness: 0.5),
          const SizedBox(height: 8),
          TableCalendar(
            focusedDay: _focusedDay,
            firstDay: DateTime.now(),
            lastDay: DateTime.utc(2100, 12, 31),
            rowHeight: isSmallDevice ? 38 : 44,
            daysOfWeekHeight: isSmallDevice ? 22 : 28,
            sixWeekMonthsEnforced: false,
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                _selectedDay = selectedDay;
                _focusedDay = focusedDay;
              });
              widget.onDateSelected(selectedDay);
            },
            onPageChanged: (focusedDay) => _focusedDay = focusedDay,
            enabledDayPredicate: (day) {
              return !day.isBefore(
                DateTime.now().subtract(const Duration(days: 1)),
              );
            },
            headerStyle: HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
              leftChevronIcon: const Icon(
                FeatherIcons.chevronLeft,
                size: 18,
                color: AppColors.textPrimary,
              ),
              rightChevronIcon: const Icon(
                FeatherIcons.chevronRight,
                size: 18,
                color: AppColors.textPrimary,
              ),
              headerPadding: const EdgeInsets.symmetric(vertical: 4),
              titleTextFormatter: (date, locale) =>
                  DateFormat.yMMMM(locale).format(date),
              titleTextStyle: AppTextStyles.h3.copyWith(fontSize: 15),
            ),
            calendarStyle: CalendarStyle(
              selectedDecoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              todayDecoration: BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primary,
                  width: 1,
                ),
              ),
              todayTextStyle: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
              cellMargin: const EdgeInsets.all(3),
              defaultTextStyle: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textPrimary,
              ),
              weekendTextStyle: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(AppDimens.radiusSmall),
            ),
            child: Row(
              children: [
                const Icon(
                  FeatherIcons.info,
                  color: AppColors.primary,
                  size: 15,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Pick a day that works well for your schedule.',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.primaryDark,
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
