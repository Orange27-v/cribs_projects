import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/constants/app_dimens.dart';
import 'package:cribs_arena/core/constants/app_text_styles.dart';
import 'package:cribs_arena/core/navigation/app_navigator.dart';
import 'package:cribs_arena/screens/main_layout.dart';
import 'package:cribs_arena/screens/schedule/schedule_screen.dart';
import 'package:cribs_arena/widgets/app_network_image.dart';
import 'package:cribs_arena/widgets/content_card.dart';
import 'package:cribs_arena/widgets/status_badge.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class BookingConfirmationScreen extends StatelessWidget {
  final String agentName;
  final String agentImageUrl;
  final String? propertyImageUrl;
  final DateTime selectedDate;
  final String formattedTime;

  const BookingConfirmationScreen({
    super.key,
    required this.agentName,
    required this.agentImageUrl,
    this.propertyImageUrl,
    required this.selectedDate,
    required this.formattedTime,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: AppDimens.screenInsets,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: const BoxDecoration(
                    color: AppColors.successLight,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    FeatherIcons.checkCircle,
                    size: 34,
                    color: AppColors.success,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Center(
                child: StatusBadge(
                  text: 'Inspection Confirmed',
                  color: AppColors.success,
                  backgroundColor: AppColors.successLight,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Booked with $agentName',
                textAlign: TextAlign.center,
                style: AppTextStyles.h1.copyWith(fontSize: 22),
              ),
              const SizedBox(height: 6),
              Text(
                'Your agent has been notified and your schedule has been updated.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium,
              ),
              const SizedBox(height: 24),
              ContentCard(
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: AppDimens.mediaHeight(
                        context,
                        fraction: 0.18,
                        minHeight: 132,
                        maxHeight: 200,
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(AppDimens.radius),
                            ),
                            child: AppNetworkImage(
                              imagePath: propertyImageUrl,
                              fallbackAsset:
                                  'assets/images/property_skeleton.jpg',
                            ),
                          ),
                          Positioned(
                            bottom: 12,
                            left: 12,
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.surface,
                                      width: 2,
                                    ),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: AppNetworkImage.avatar(
                                    imagePath: agentImageUrl,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  DateFormat('EEE, MMM d, yyyy')
                                      .format(selectedDate),
                                  style:
                                      AppTextStyles.h3.copyWith(fontSize: 15),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(
                                      FeatherIcons.clock,
                                      size: 13,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      formattedTime,
                                      style: AppTextStyles.bodyMedium.copyWith(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          FilledButton.tonal(
                            onPressed: () => AppNavigator.push(
                              context,
                              const MyScheduleScreen(),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primaryLight,
                              foregroundColor: AppColors.primary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppDimens.radiusPill,
                                ),
                              ),
                            ),
                            child: const Text(
                              'View',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              OutlinedButton(
                onPressed: () =>
                    AppNavigator.push(context, const MyScheduleScreen()),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(
                    color: AppColors.primary,
                    width: 1,
                  ),
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                  ),
                ),
                child: const Text(
                  'View My Schedule',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: () =>
                    AppNavigator.replaceAll(context, const MainLayout()),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.textInverse,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                  ),
                ),
                child: const Text(
                  'Back to Discover',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
