import '../entities/product.dart';

class ConsumptionDurationResult {
  final DateTime startDate;
  final DateTime endDate;
  final int totalDays;
  final bool fromOpenedDate;

  const ConsumptionDurationResult({
    required this.startDate,
    required this.endDate,
    required this.totalDays,
    required this.fromOpenedDate,
  });
}

/// Calculates product usage duration from `openedDate` (preferred) or `purchaseDate`
/// until `consumedAt` using calendar-day UTC normalization.
class ConsumptionDurationService {
  const ConsumptionDurationService();

  ConsumptionDurationResult? calculate(Product product) {
    final endDate = product.consumedAt;
    if (endDate == null) return null;

    final startDate = product.openedDate ?? product.purchaseDate;
    if (startDate == null) return null;

    final normalizedStart = DateTime.utc(
      startDate.year,
      startDate.month,
      startDate.day,
    );
    final normalizedEnd = DateTime.utc(
      endDate.year,
      endDate.month,
      endDate.day,
    );

    final totalDays = normalizedEnd.difference(normalizedStart).inDays;
    if (totalDays < 0) return null;

    return ConsumptionDurationResult(
      startDate: startDate,
      endDate: endDate,
      totalDays: totalDays,
      fromOpenedDate: product.openedDate != null,
    );
  }

  String formatDays(int totalDays) {
    if (totalDays <= 0) {
      return 'Less than 1 day';
    }
    if (totalDays < 30) {
      return '$totalDays ${totalDays == 1 ? 'day' : 'days'}';
    }
    if (totalDays < 365) {
      final months = totalDays ~/ 30;
      final remainingDays = totalDays % 30;
      final monthLabel = '$months ${months == 1 ? 'month' : 'months'}';
      if (remainingDays == 0) {
        return monthLabel;
      }
      return '$monthLabel $remainingDays ${remainingDays == 1 ? 'day' : 'days'}';
    }
    final years = totalDays ~/ 365;
    final remainingMonths = (totalDays % 365) ~/ 30;
    final yearLabel = '$years ${years == 1 ? 'year' : 'years'}';
    if (remainingMonths == 0) {
      return yearLabel;
    }
    return '$yearLabel $remainingMonths ${remainingMonths == 1 ? 'month' : 'months'}';
  }

  String? formatDuration(Product product) {
    final result = calculate(product);
    if (result == null) return null;
    return formatDays(result.totalDays);
  }

  String? formatUsageLabel(Product product) {
    final result = calculate(product);
    if (result == null) return null;
    final formatted = formatDays(result.totalDays);
    final origin = result.fromOpenedDate ? 'since opened' : 'since purchased';
    return 'Usage duration: $formatted ($origin)';
  }
}

