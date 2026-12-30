import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/screens/schedule/schedule_card.dart';
import 'package:cribs_arena/services/booking_service.dart';
import 'package:cribs_arena/services/update_inspection_services.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/segmented_pill_bar.dart';
import 'package:cribs_arena/widgets/state_views.dart';
import 'package:cribs_arena/widgets/widgets.dart';

class MyScheduleScreen extends StatefulWidget {
  const MyScheduleScreen({super.key});

  @override
  State<MyScheduleScreen> createState() => _MyScheduleScreenState();
}

class _MyScheduleScreenState extends State<MyScheduleScreen> {
  final BookingService _bookingService = BookingService();
  final UpdateInspectionService _updateInspectionService =
      UpdateInspectionService();

  int _selectedTabIndex = 0;
  bool _isLoading = true;
  String? _error;
  List<dynamic> _todayBookings = [];
  List<dynamic> _upcomingBookings = [];
  List<dynamic> _pastBookings = [];
  String _selectedFilter = 'All';

  static const List<String> _filters = [
    'All',
    'Scheduled',
    'Confirmed',
    'Completed',
    'Cancelled',
    'No show',
  ];

  @override
  void initState() {
    super.initState();
    _fetchBookings();
  }

  @override
  void dispose() {
    _updateInspectionService.dispose();
    super.dispose();
  }

  Future<void> _fetchBookings() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final bookings = await _bookingService.getMyBookings();
      if (!mounted) return;
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      DateTime parseCreated(dynamic b) {
        final raw = (b['created_at'] ?? b['inspection_date'])?.toString() ?? '';
        return DateTime.tryParse(raw) ?? DateTime.fromMillisecondsSinceEpoch(0);
      }

      DateTime parseInspectionDay(dynamic b) {
        final raw = b['inspection_date']?.toString() ?? '';
        final parsed = DateTime.tryParse(raw) ?? now;
        return DateTime(parsed.year, parsed.month, parsed.day);
      }

      final todayList = <dynamic>[];
      final upcomingList = <dynamic>[];
      final pastList = <dynamic>[];

      for (final b in bookings) {
        final day = parseInspectionDay(b);
        if (day == today) {
          todayList.add(b);
        } else if (day.isAfter(today)) {
          upcomingList.add(b);
        } else {
          pastList.add(b);
        }
      }

      int sortRecent(dynamic a, dynamic b) =>
          parseCreated(b).compareTo(parseCreated(a));
      todayList.sort(sortRecent);
      upcomingList.sort(sortRecent);
      pastList.sort(sortRecent);

      setState(() {
        _todayBookings = todayList;
        _upcomingBookings = upcomingList;
        _pastBookings = pastList;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = getErrorMessage(e);
        _isLoading = false;
      });
    }
  }

  List<dynamic> _filterBookings(List<dynamic> bookings) {
    if (_selectedFilter == 'All') return bookings;
    final target = _selectedFilter.toLowerCase();
    return bookings.where((booking) {
      final status =
          (booking['status'] as String? ?? 'scheduled').toLowerCase();
      if (target == 'confirmed') return status == 'scheduled';
      if (target == 'no show') return status == 'no_show' || status == 'no show';
      return status == target;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final todayFiltered = _filterBookings(_todayBookings);
    final upcomingFiltered = _filterBookings(_upcomingBookings);
    final pastFiltered = _filterBookings(_pastBookings);

    final activeList = switch (_selectedTabIndex) {
      0 => todayFiltered,
      1 => upcomingFiltered,
      _ => pastFiltered,
    };

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          AppHeaderBar(
            title: 'My Schedule',
            bottom: SegmentedPillBar(
              padding: const EdgeInsets.fromLTRB(
                AppDimens.screenPaddingH,
                0,
                AppDimens.screenPaddingH,
                10,
              ),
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
              onChanged: (i) => setState(() => _selectedTabIndex = i),
            ),
          ),
          Container(
            color: AppColors.surface,
            height: 46,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimens.screenPaddingH,
                vertical: 7,
              ),
              itemCount: _filters.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, index) {
                final filter = _filters[index];
                final selected = filter == _selectedFilter;
                return ChoiceChip(
                  label: Text(filter),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedFilter = filter),
                  selectedColor: AppColors.primaryLight,
                  backgroundColor: AppColors.surface,
                  side: BorderSide(
                    color: selected ? AppColors.primary : AppColors.border,
                    width: AppDimens.borderWidth,
                  ),
                  labelStyle: AppTextStyles.caption.copyWith(
                    color:
                        selected ? AppColors.primary : AppColors.textSecondary,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                  ),
                  visualDensity: VisualDensity.compact,
                  showCheckmark: false,
                );
              },
            ),
          ),
          const Divider(height: 0.5, thickness: 0.5),
          Expanded(
            child: _isLoading
                ? const LoadingIndicatorView(message: 'Loading inspections...')
                : _error != null
                    ? ErrorStateView(
                        message: _error!,
                        onRetry: _fetchBookings,
                      )
                    : activeList.isEmpty
                        ? EmptyStateView(
                            icon: FeatherIcons.calendar,
                            title: _selectedTabIndex == 2
                                ? 'No past appointments'
                                : 'No appointments scheduled',
                            subtitle:
                                'Property inspections you book will appear here.',
                          )
                        : RefreshIndicator(
                            color: AppColors.primary,
                            onRefresh: _fetchBookings,
                            child: ListView.builder(
                              padding: AppDimens.screenInsets,
                              itemCount: activeList.length,
                              itemBuilder: (_, index) => ScheduleCard(
                                booking: activeList[index],
                                onStatusChanged: _fetchBookings,
                                updateInspectionService:
                                    _updateInspectionService,
                              ),
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
