import 'package:equatable/equatable.dart';
import '../../../categories/domain/entities/category.dart';
import '../../domain/entities/calendar_product_event.dart';
import '../../domain/usecases/get_products_by_date_range.dart';

abstract class CalendarState extends Equatable {
  const CalendarState();

  @override
  List<Object?> get props => [];
}

class CalendarLoading extends CalendarState {
  const CalendarLoading();
}

class CalendarLoaded extends CalendarState {
  final DateTime focusedMonth;
  final DateTime selectedDay;
  final Map<DateTime, List<CalendarProductEvent>> eventsByDate;
  final Map<String, Category> categoriesMap;

  const CalendarLoaded({
    required this.focusedMonth,
    required this.selectedDay,
    required this.eventsByDate,
    this.categoriesMap = const {},
  });

  List<CalendarProductEvent> eventsForDay(DateTime day) {
    final normalized = GetProductsByDateRange.normalizeDate(day);
    return eventsByDate[normalized] ?? const [];
  }

  List<CalendarProductEvent> get selectedDayEvents => eventsForDay(selectedDay);

  int get monthExpCount {
    var count = 0;
    for (final entry in eventsByDate.entries) {
      if (entry.key.year == focusedMonth.year &&
          entry.key.month == focusedMonth.month) {
        count += entry.value.where((e) => e.isExpiry).length;
      }
    }
    return count;
  }

  int get monthPaoCount {
    var count = 0;
    for (final entry in eventsByDate.entries) {
      if (entry.key.year == focusedMonth.year &&
          entry.key.month == focusedMonth.month) {
        count += entry.value.where((e) => e.isPao).length;
      }
    }
    return count;
  }

  @override
  List<Object?> get props => [
        focusedMonth,
        selectedDay,
        eventsByDate,
        categoriesMap,
      ];
}

class CalendarError extends CalendarState {
  final String message;

  const CalendarError(this.message);

  @override
  List<Object?> get props => [message];
}

