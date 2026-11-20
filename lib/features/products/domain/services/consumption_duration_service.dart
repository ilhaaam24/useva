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
      return 'Kurang dari 1 hari';
    }
    if (totalDays < 30) {
      return '$totalDays hari';
    }
    if (totalDays < 365) {
      final months = totalDays ~/ 30;
      final remainingDays = totalDays % 30;
      if (remainingDays == 0) {
        return '$months bulan';
      }
      return '$months bulan $remainingDays hari';
    }
    final years = totalDays ~/ 365;
    final remainingMonths = (totalDays % 365) ~/ 30;
    if (remainingMonths == 0) {
      return '$years tahun';
    }
    return '$years tahun $remainingMonths bulan';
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
    final origin = result.fromOpenedDate ? 'sejak dibuka' : 'sejak dibeli';
    return 'Durasi pakai: $formatted ($origin)';
  }
}

