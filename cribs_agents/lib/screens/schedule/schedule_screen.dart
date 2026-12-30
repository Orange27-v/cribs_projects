import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/screens/schedule/schedule_card.dart';
import 'package:cribs_agents/services/schedule_service.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/segmented_pill_bar.dart';
import 'package:cribs_agents/widgets/shimmer_box.dart';
import 'package:cribs_agents/widgets/state_views.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

/// Responsive schedule workspace keeping Today / Upcoming / Past tabs strictly
/// date-partitioned while filtering within each bucket by status.
class MyScheduleScreen extends StatefulWidget {
  final int initialTabIndex;
  final String initialFilterStatus;

  const MyScheduleScreen({
    super.key,
    this.initialTabIndex = 0,
    this.initialFilterStatus = 'All appointments',
  });

  @override
  State<MyScheduleScreen> createState() => _MyScheduleScreenState();
}

class _MyScheduleScreenState extends State<MyScheduleScreen> {
  static const List<String> _statusOptions = [
    'All appointments',
    'Scheduled',
    'Confirmed',
    'Completed',
    'Cancelled',
    'No show',
  ];

  final ScheduleService _scheduleService = ScheduleService();

  bool _isLoading = true;
  String? _error;
  List<dynamic> _todayInspections = [];
  List<dynamic> _upcomingInspections = [];
  List<dynamic> _pastInspections = [];
  late int _selectedTabIndex;
  late String _selectedFilter;

  @override
  void initState() {
    super.initState();
    _selectedTabIndex = widget.initialTabIndex.clamp(0, 2);
    _selectedFilter = _statusOptions.contains(widget.initialFilterStatus)
        ? widget.initialFilterStatus
        : 'All appointments';
    _fetchInspections();
  }

  /// Filter strictly inside the active tab's list rather than across all dates.
  List<dynamic> _filterInspections(List<dynamic> inspections) {
    if (_selectedFilter == 'All appointments') {
      return inspections;
    }
    final target = _selectedFilter.toLowerCase();
    return inspections.where((inspection) {
      final status = inspection['status']?.toString().toLowerCase() ?? '';
      return status == target;
    }).toList();
  }

  Future<void> _fetchInspections() async {
    if (mounted) {
      setState(() {
        _error = null;
      });
    }
    try {
      final inspections = await _scheduleService.getAgentInspections();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      final todayList = <dynamic>[];
      final upcomingList = <dynamic>[];
      final pastList = <dynamic>[];

      for (final item in inspections) {
        final rawDate = item['inspection_date']?.toString();
        final parsed = rawDate != null ? DateTime.tryParse(rawDate) : null;
        if (parsed == null) {
          upcomingList.add(item);
          continue;
        }
        final day = DateTime(parsed.year, parsed.month, parsed.day);
        if (day == today) {
          todayList.add(item);
        } else if (day.isAfter(today)) {
          upcomingList.add(item);
        } else {
          pastList.add(item);
        }
      }

      if (!mounted) return;
      setState(() {
        _todayInspections = todayList;
        _upcomingInspections = upcomingList;
        _pastInspections = pastList;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  List<dynamic> get _activeBucket {
    switch (_selectedTabIndex) {
      case 1:
        return _upcomingInspections;
      case 2:
        return _pastInspections;
      default:
        return _todayInspections;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hPad = AppDimens.horizontalPadding(context);
    final todayFiltered = _filterInspections(_todayInspections);
    final upcomingFiltered = _filterInspections(_upcomingInspections);
    final pastFiltered = _filterInspections(_pastInspections);
    final activeList = _filterInspections(_activeBucket);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppHeaderBar(title: 'My Schedule'),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    Text(
                      'Status:',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceSubtle,
                          borderRadius: BorderRadius.circular(AppDimens.radius),
                          border: Border.all(
                            color: AppColors.border,
                            width: AppDimens.borderWidth,
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedFilter,
                            isDense: true,
                            isExpanded: true,
                            icon: const Icon(
                              FeatherIcons.chevronDown,
                              size: 16,
                              color: AppColors.textSecondary,
                            ),
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                            items: _statusOptions
                                .map(
                                  (label) => DropdownMenuItem<String>(
                                    value: label,
                                    child: Text(label),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _selectedFilter = value);
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SegmentedPillBar(
                  items: [
                    SegmentTabItem(
                      label: 'Today',
                      badgeCount: todayFiltered.length,
                    ),
                    SegmentTabItem(
                      label: 'Upcoming',
                      badgeCount: upcomingFiltered.length,
                    ),
                    SegmentTabItem(
                      label: 'Past',
                      badgeCount: pastFiltered.length,
                    ),
                  ],
                  selectedIndex: _selectedTabIndex,
                  onChanged: (idx) => setState(() => _selectedTabIndex = idx),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _isLoading
                ? ListView.separated(
                    padding: EdgeInsets.all(hPad),
                    itemCount: 4,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, __) => const SkeletonPropertyRow(),
                  )
                : _error != null
                    ? ErrorStateView(
                        message: _error!,
                        onRetry: () {
                          setState(() {
                            _isLoading = true;
                            _error = null;
                          });
                          _fetchInspections();
                        },
                      )
                    : CustomRefreshIndicator(
                        onRefresh: _fetchInspections,
                        child: _buildInspectionList(activeList),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildInspectionList(List<dynamic> inspections) {
    if (inspections.isEmpty) {
      final tabLabel = _selectedTabIndex == 1
          ? 'upcoming'
          : _selectedTabIndex == 2
              ? 'past'
              : "today's";
      return ListView(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 56),
            child: EmptyStateView(
              icon: FeatherIcons.calendar,
              title: 'No $tabLabel appointments',
              subtitle: _selectedFilter == 'All appointments'
                  ? 'Booked property inspections appear here as soon as clients schedule.'
                  : 'No $_selectedFilter appointments found in this tab.',
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      padding: EdgeInsets.all(AppDimens.horizontalPadding(context)),
      itemCount: inspections.length,
      itemBuilder: (_, index) => ScheduleCard(inspection: inspections[index]),
    );
  }
}
