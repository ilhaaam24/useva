import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_date_formatter.dart';
import '../../../../core/utils/platform_adaptive.dart';
import '../../../../core/widgets/ios_surface.dart';
import '../../../categories/domain/entities/category.dart';
import '../../domain/entities/calendar_product_event.dart';
import '../bloc/calendar_cubit.dart';
import '../bloc/calendar_state.dart';

class CalendarScreen extends StatelessWidget {
  final DateTime? initialDate;

  const CalendarScreen({super.key, this.initialDate});

  @override
  Widget build(BuildContext context) {
    final isApple = PlatformAdaptive.isIOS(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return BlocProvider(
      create: (_) => sl<CalendarCubit>()..loadCalendar(initialDate: initialDate),
      child: Builder(
        builder: (context) {
          return Scaffold(
            key: const Key('calendar_screen'),
            appBar: AppBar(
              centerTitle: isApple,
              title: const Text('EXP & PAO Calendar'),
              actions: [
                TextButton(
                  key: const Key('calendar_today_button'),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    context
                        .read<CalendarCubit>()
                        .jumpToToday(today: initialDate);
                  },
                  child: const Text(
                    'Today',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            body: BlocBuilder<CalendarCubit, CalendarState>(
              builder: (context, state) {
                if (state is CalendarLoading) {
                  return const Center(
                    child: CircularProgressIndicator.adaptive(),
                  );
                }

                if (state is CalendarError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            isApple
                                ? CupertinoIcons.exclamationmark_triangle
                                : Icons.error_outline,
                            size: 44,
                            color: Theme.of(context).colorScheme.error,
                          ),
                          const SizedBox(height: 12),
                          Text(state.message, textAlign: TextAlign.center),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: () => context
                                .read<CalendarCubit>()
                                .loadCalendar(initialDate: initialDate),
                            child: const Text('Reload'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                if (state is CalendarLoaded) {
                  final surfaceColor =
                      isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
                  final subtleColor =
                      isDark ? AppColors.subtleDark : AppColors.subtleLight;
                  final borderColor =
                      isDark ? AppColors.borderDark : AppColors.borderLight;
                  final primaryText =
                      isDark ? AppColors.offWhite : AppColors.inkLight;
                  final mutedText = isDark
                      ? AppColors.mutedTextDark
                      : AppColors.mutedTextLight;

                  final selectedEvents = state.selectedDayEvents;

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
                    children: [
                      // Monthly TableCalendar Card with integrated compact legend
                      Container(
                        decoration: IosSurface.cardDecoration(
                          context,
                          radius: 20,
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            Padding(
                              key: const Key('calendar_legend'),
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                11,
                                16,
                                10,
                              ),
                              child: Row(
                                children: [
                                  _buildLegendItem(
                                    dotColor: AppColors.primaryBlue,
                                    label: 'EXP (${state.monthExpCount})',
                                    textColor: primaryText,
                                  ),
                                  const SizedBox(width: 16),
                                  _buildLegendItem(
                                    dotColor: AppColors.skincareAndBeauty,
                                    label: 'PAO (${state.monthPaoCount})',
                                    textColor: primaryText,
                                  ),
                                  const Spacer(),
                                  Text(
                                    'This month',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: mutedText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Divider(
                              height: 0.5,
                              thickness: 0.5,
                              color: borderColor,
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
                              child: TableCalendar<CalendarProductEvent>(
                                key: const Key('table_calendar_widget'),
                                firstDay: DateTime(2020, 1, 1),
                                lastDay: DateTime(2040, 12, 31),
                                focusedDay: state.focusedMonth,
                                currentDay: initialDate ?? DateTime.now(),
                                selectedDayPredicate: (day) =>
                                    isSameDay(state.selectedDay, day),
                                calendarFormat: CalendarFormat.month,
                                availableCalendarFormats: const {
                                  CalendarFormat.month: 'Month',
                                },
                                eventLoader: state.eventsForDay,
                                onDaySelected: (selectedDay, focusedDay) {
                                  HapticFeedback.selectionClick();
                                  context
                                      .read<CalendarCubit>()
                                      .selectDay(selectedDay, focusedDay);
                                },
                                onPageChanged: (focusedDay) {
                                  context
                                      .read<CalendarCubit>()
                                      .changeFocusedMonth(focusedDay);
                                },
                                headerStyle: HeaderStyle(
                                  formatButtonVisible: false,
                                  titleCentered: true,
                                  titleTextStyle: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: primaryText,
                                  ),
                                  leftChevronIcon: Icon(
                                    isApple
                                        ? CupertinoIcons.chevron_left
                                        : Icons.chevron_left,
                                    color: primaryText,
                                  ),
                                  rightChevronIcon: Icon(
                                    isApple
                                        ? CupertinoIcons.chevron_right
                                        : Icons.chevron_right,
                                    color: primaryText,
                                  ),
                                ),
                                daysOfWeekStyle: DaysOfWeekStyle(
                                  weekdayStyle: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: mutedText,
                                  ),
                                  weekendStyle: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: mutedText,
                                  ),
                                ),
                                calendarStyle: CalendarStyle(
                                  defaultTextStyle: TextStyle(
                                    color: primaryText,
                                  ),
                                  weekendTextStyle: TextStyle(
                                    color: primaryText,
                                  ),
                                  outsideTextStyle: TextStyle(color: mutedText),
                                  todayDecoration: BoxDecoration(
                                    color: subtleColor,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.primaryBlue,
                                      width: 1.5,
                                    ),
                                  ),
                                  todayTextStyle: TextStyle(
                                    color: isDark
                                        ? AppColors.lightBlue
                                        : AppColors.primaryBlue,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  selectedDecoration: const BoxDecoration(
                                    color: AppColors.primaryBlue,
                                    shape: BoxShape.circle,
                                  ),
                                  selectedTextStyle: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                calendarBuilders: CalendarBuilders(
                                  markerBuilder: (context, day, events) {
                                    if (events.isEmpty) return null;
                                    final hasExp =
                                        events.any((e) => e.isExpiry);
                                    final hasPao = events.any((e) => e.isPao);
                                    final dateTag =
                                        '${day.year}-${day.month}-${day.day}';

                                    return Positioned(
                                      bottom: 4,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (hasExp)
                                            Container(
                                              key: Key(
                                                'calendar_marker_exp_$dateTag',
                                              ),
                                              width: 6,
                                              height: 6,
                                              margin:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 1.5,
                                                  ),
                                              decoration: const BoxDecoration(
                                                color: AppColors.primaryBlue,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                          if (hasPao)
                                            Container(
                                              key: Key(
                                                'calendar_marker_pao_$dateTag',
                                              ),
                                              width: 6,
                                              height: 6,
                                              margin:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 1.5,
                                                  ),
                                              decoration: const BoxDecoration(
                                                color:
                                                    AppColors.skincareAndBeauty,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Selected Date Header & Event List (Task 13.5)
                      Row(
                        children: [
                          Text(
                            AppDateFormatter.long(state.selectedDay),
                            key: const Key('calendar_selected_date_title'),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: primaryText,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: surfaceColor,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${selectedEvents.length} ${selectedEvents.length == 1 ? 'event' : 'events'}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: mutedText,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      AnimatedSwitcher(
                        duration: disableAnimations
                            ? Duration.zero
                            : const Duration(milliseconds: 200),
                        child: selectedEvents.isEmpty
                            ? Container(
                                key: ValueKey(
                                  'empty_${state.selectedDay.toIso8601String()}',
                                ),
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 22,
                                ),
                                decoration: IosSurface.cardDecoration(
                                  context,
                                  radius: 18,
                                ),
                                child: Text(
                                  'No schedule.',
                                  key: const Key('calendar_day_empty'),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: mutedText,
                                  ),
                                ),
                              )
                            : Column(
                                key: ValueKey(
                                  'events_${state.selectedDay.toIso8601String()}',
                                ),
                                children: selectedEvents
                                    .map(
                                      (event) => _buildEventTile(
                                        context,
                                        event: event,
                                        category: state.categoriesMap[
                                            event.product.categoryId],
                                        isApple: isApple,
                                        isDark: isDark,
                                      ),
                                    )
                                    .toList(),
                              ),
                      ),
                    ],
                  );
                }

                return const SizedBox.shrink();
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildLegendItem({
    required Color dotColor,
    required String label,
    required Color textColor,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: dotColor,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
      ],
    );
  }

  Widget _buildEventTile(
    BuildContext context, {
    required CalendarProductEvent event,
    required Category? category,
    required bool isApple,
    required bool isDark,
  }) {
    final subtleColor = isDark ? AppColors.subtleDark : AppColors.subtleLight;
    final primaryText = isDark ? AppColors.offWhite : AppColors.inkLight;
    final mutedText =
        isDark ? AppColors.mutedTextDark : AppColors.mutedTextLight;

    final typeColor =
        event.isExpiry ? AppColors.primaryBlue : AppColors.skincareAndBeauty;
    final typeBg = event.isExpiry
        ? (isDark ? const Color(0xFF0A2444) : const Color(0xFFEAF3FF))
        : (isDark ? const Color(0xFF2D1624) : const Color(0xFFFFEDF4));
    final typeTextColor = event.isExpiry
        ? (isDark ? AppColors.lightBlue : AppColors.primaryBlue)
        : (isDark ? const Color(0xFFFF6482) : AppColors.skincareAndBeauty);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        decoration: IosSurface.cardDecoration(context, radius: 18),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: Key(
              'calendar_event_tile_${event.product.id}_${event.dateType.name}',
            ),
            onTap: () {
              HapticFeedback.selectionClick();
              context.push(AppRouter.productDetailPath(event.product.id));
            },
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: subtleColor,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      event.isExpiry
                          ? (isApple
                              ? CupertinoIcons.calendar
                              : Icons.event_busy_outlined)
                          : (isApple
                              ? CupertinoIcons.timer
                              : Icons.timelapse_outlined),
                      size: 18,
                      color: typeColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event.product.name,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.2,
                            color: primaryText,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${category?.name ?? "Other"} · ${event.statusLabel}',
                          style: TextStyle(fontSize: 12, color: mutedText),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: typeBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      event.dateType.displayName,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: typeTextColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    isApple
                        ? CupertinoIcons.chevron_right
                        : Icons.chevron_right,
                    size: 16,
                    color: mutedText,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

