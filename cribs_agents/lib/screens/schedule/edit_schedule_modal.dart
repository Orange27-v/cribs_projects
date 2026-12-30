import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'date_picker_modal.dart';
import 'time_picker_modal.dart';

class EditScheduleModal extends StatefulWidget {
  const EditScheduleModal({super.key});

  @override
  State<EditScheduleModal> createState() => _EditScheduleModalState();
}

class _EditScheduleModalState extends State<EditScheduleModal> {
  String _selectedInspectionType = 'House';
  final List<String> _inspectionTypes = [
    'House',
    'Land',
    'Commercial',
    'Apartment',
  ];
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(AppDimens.radiusLarge),
          topRight: Radius.circular(AppDimens.radiusLarge),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildDropdownRow(
            'Select Inspection type',
            _selectedInspectionType,
            _inspectionTypes,
          ),
          const SizedBox(height: 12),
          _buildSelectRow(
            const Icon(FeatherIcons.calendar,
                color: AppColors.textSecondary, size: 20),
            'Set Date',
            _selectedDate == null
                ? 'Select'
                : DateFormat('E, MMM d').format(_selectedDate!),
            onTap: () async {
              final pickedDate = await showDialog<DateTime>(
                context: context,
                builder: (context) => DatePickerModal(
                  initialDate: _selectedDate ?? DateTime.now(),
                ),
              );
              if (pickedDate != null) {
                setState(() => _selectedDate = pickedDate);
              }
            },
          ),
          const SizedBox(height: 12),
          _buildSelectRow(
            const Icon(FeatherIcons.clock,
                color: AppColors.textSecondary, size: 20),
            'Set Time',
            _selectedTime == null ? 'Select' : _selectedTime!.format(context),
            onTap: () async {
              final pickedTime = await showDialog<TimeOfDay>(
                context: context,
                builder: (context) => TimePickerModal(
                  initialTime: _selectedTime ?? TimeOfDay.now(),
                ),
              );
              if (pickedTime != null) {
                setState(() => _selectedTime = pickedTime);
              }
            },
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            text: 'Schedule Appointment',
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildDropdownRow(String title, String value, List<String> items) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        title,
        style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textPrimary),
      ),
      trailing: DropdownButton<String>(
        value: value,
        underline: const SizedBox(),
        icon: const Icon(FeatherIcons.chevronDown, size: 18),
        onChanged: (String? newValue) {
          if (newValue != null) {
            setState(() => _selectedInspectionType = newValue);
          }
        },
        items: items.map<DropdownMenuItem<String>>((String itemValue) {
          return DropdownMenuItem<String>(
            value: itemValue,
            child: Text(
              itemValue,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSelectRow(
    Widget icon,
    String title,
    String value, {
    VoidCallback? onTap,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      leading: icon,
      title: Text(
        title,
        style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textPrimary),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value, style: AppTextStyles.bodySmall),
          const SizedBox(width: 8),
          const Icon(
            FeatherIcons.chevronRight,
            size: 16,
            color: AppColors.textMuted,
          ),
        ],
      ),
    );
  }
}
