import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../categories/domain/usecases/get_categories.dart';
import '../../../products/domain/entities/product.dart';
import '../../../products/domain/repositories/product_repository.dart';
import '../../domain/usecases/get_products_by_date_range.dart';
import 'calendar_state.dart';

class CalendarCubit extends Cubit<CalendarState> {
  final ProductRepository productRepository;
  final GetProductsByDateRange getProductsByDateRange;
  final GetCategories getCategories;

  StreamSubscription<List<Product>>? _subscription;
  List<Product> _activeProducts = const [];
  Map<String, Category> _categoriesMap = const {};
  DateTime _focusedMonth;
  DateTime _selectedDay;
  DateTime? _referenceNow;

  CalendarCubit({
    required this.productRepository,
    required this.getProductsByDateRange,
    required this.getCategories,
    DateTime? initialDate,
  })  : _focusedMonth = GetProductsByDateRange.normalizeDate(
          initialDate ?? DateTime.now(),
        ),
        _selectedDay = GetProductsByDateRange.normalizeDate(
          initialDate ?? DateTime.now(),
        ),
        super(const CalendarLoading());

  Future<void> loadCalendar({DateTime? initialDate}) async {
    if (initialDate != null) {
      final normalized = GetProductsByDateRange.normalizeDate(initialDate);
      _focusedMonth = normalized;
      _selectedDay = normalized;
      _referenceNow = normalized;
    }

    emit(const CalendarLoading());
    unawaited(_subscription?.cancel());

    try {
      final categories = await getCategories();
      _categoriesMap = {for (final c in categories) c.id: c};
    } catch (_) {
      _categoriesMap = const {};
    }

    _subscription = productRepository.watchActiveProducts().listen(
      (products) {
        _activeProducts = products;
        _emitLoaded();
      },
      onError: (error) {
        emit(CalendarError('Failed to load calendar: $error'));
      },
    );
  }

  void selectDay(DateTime day, DateTime focusedMonth) {
    _selectedDay = GetProductsByDateRange.normalizeDate(day);
    _focusedMonth = GetProductsByDateRange.normalizeDate(focusedMonth);
    _emitLoaded();
  }

  void changeFocusedMonth(DateTime focusedMonth) {
    _focusedMonth = GetProductsByDateRange.normalizeDate(focusedMonth);
    _emitLoaded();
  }

  void jumpToToday({DateTime? today}) {
    final target = GetProductsByDateRange.normalizeDate(
      today ?? _referenceNow ?? DateTime.now(),
    );
    _focusedMonth = target;
    _selectedDay = target;
    _emitLoaded();
  }

  void _emitLoaded() {
    // Include 7 days before and after the focused month so trailing/leading grid dates show markers
    final monthStart = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final monthEnd = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0);
    final rangeStart = monthStart.subtract(const Duration(days: 7));
    final rangeEnd = monthEnd.add(const Duration(days: 7));

    final events = getProductsByDateRange.groupEventsInRange(
      products: _activeProducts,
      start: rangeStart,
      end: rangeEnd,
      now: _referenceNow,
    );

    emit(
      CalendarLoaded(
        focusedMonth: _focusedMonth,
        selectedDay: _selectedDay,
        eventsByDate: events,
        categoriesMap: _categoriesMap,
      ),
    );
  }

  @override
  Future<void> close() {
    unawaited(_subscription?.cancel());
    return super.close();
  }
}

