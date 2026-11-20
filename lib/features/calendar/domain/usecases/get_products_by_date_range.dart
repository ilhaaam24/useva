import '../../../../core/constants/enums.dart';
import '../../../products/domain/entities/product.dart';
import '../../../products/domain/repositories/product_repository.dart';
import '../../../products/domain/services/date_calculation_service.dart';
import '../entities/calendar_product_event.dart';

class GetProductsByDateRange {
  final ProductRepository productRepository;
  final DateCalculationService dateCalculationService;

  GetProductsByDateRange({
    required this.productRepository,
    this.dateCalculationService = const DateCalculationService(),
  });

  static DateTime normalizeDate(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  Future<Map<DateTime, List<CalendarProductEvent>>> call({
    required DateTime start,
    required DateTime end,
    DateTime? now,
  }) async {
    final activeProducts = await productRepository.getActiveProducts();
    return groupEventsInRange(
      products: activeProducts,
      start: start,
      end: end,
      now: now,
    );
  }

  Stream<Map<DateTime, List<CalendarProductEvent>>> watchRange({
    required DateTime start,
    required DateTime end,
    DateTime? now,
  }) {
    return productRepository.watchActiveProducts().map(
          (products) => groupEventsInRange(
            products: products,
            start: start,
            end: end,
            now: now,
          ),
        );
  }

  Map<DateTime, List<CalendarProductEvent>> groupEventsInRange({
    required List<Product> products,
    required DateTime start,
    required DateTime end,
    DateTime? now,
  }) {
    final normalizedStart = normalizeDate(start);
    final normalizedEnd = normalizeDate(end);
    final result = <DateTime, List<CalendarProductEvent>>{};

    bool isInRange(DateTime date) {
      return !date.isBefore(normalizedStart) && !date.isAfter(normalizedEnd);
    }

    for (final product in products) {
      if (!product.isActive) continue;

      final status = dateCalculationService.getDateStatus(product, now: now);
      final statusLabel =
          dateCalculationService.getDateStatusLabel(product, now: now);

      if (product.expiryDate != null) {
        final expDay = normalizeDate(product.expiryDate!);
        if (isInRange(expDay)) {
          result.putIfAbsent(expDay, () => []).add(
                CalendarProductEvent(
                  product: product,
                  dateType: ReminderDateType.expiry,
                  eventDate: expDay,
                  status: status,
                  statusLabel: statusLabel,
                ),
              );
        }
      }

      final paoEndDate =
          dateCalculationService.calculatePaoEndDateForProduct(product);
      if (paoEndDate != null) {
        final paoDay = normalizeDate(paoEndDate);
        if (isInRange(paoDay)) {
          result.putIfAbsent(paoDay, () => []).add(
                CalendarProductEvent(
                  product: product,
                  dateType: ReminderDateType.pao,
                  eventDate: paoDay,
                  status: status,
                  statusLabel: statusLabel,
                ),
              );
        }
      }
    }

    // Sort events on each day: EXP first, then PAO, then alphabetically by name
    for (final list in result.values) {
      list.sort((a, b) {
        final typeCmp = a.dateType.index.compareTo(b.dateType.index);
        if (typeCmp != 0) return typeCmp;
        return a.product.name
            .toLowerCase()
            .compareTo(b.product.name.toLowerCase());
      });
    }

    return result;
  }
}

