import 'package:equatable/equatable.dart';
import '../../../../core/constants/enums.dart';
import '../../../products/domain/entities/product.dart';

class HistoryInsights extends Equatable {
  final int totalConsumed;
  final int totalDiscarded;
  final double totalConsumedValue;
  final double totalDiscardedValue;
  final String? topWastedCategoryId;
  final int topWastedCategoryCount;

  const HistoryInsights({
    required this.totalConsumed,
    required this.totalDiscarded,
    required this.totalConsumedValue,
    required this.totalDiscardedValue,
    this.topWastedCategoryId,
    this.topWastedCategoryCount = 0,
  });

  int get totalCompleted => totalConsumed + totalDiscarded;

  int get usageEfficiencyPercent {
    if (totalCompleted == 0) return 100;
    return ((totalConsumed / totalCompleted) * 100).round();
  }

  double get usageEfficiencyRatio {
    if (totalCompleted == 0) return 1.0;
    return (totalConsumed / totalCompleted).clamp(0.0, 1.0);
  }

  @override
  List<Object?> get props => [
        totalConsumed,
        totalDiscarded,
        totalConsumedValue,
        totalDiscardedValue,
        topWastedCategoryId,
        topWastedCategoryCount,
      ];
}

/// Computes consumption efficiency, spent vs wasted value, and top wasted category
/// from completed (consumed & discarded) product history.
class HistoryAnalyticsService {
  const HistoryAnalyticsService();

  HistoryInsights compute(List<Product> historyProducts) {
    int consumed = 0;
    int discarded = 0;
    double consumedValue = 0;
    double discardedValue = 0;
    final wastedByCategory = <String, int>{};

    for (final product in historyProducts) {
      final price = product.purchasePrice ?? 0;
      if (product.lifecycleStatus == LifecycleStatus.consumed) {
        consumed++;
        consumedValue += price;
      } else if (product.lifecycleStatus == LifecycleStatus.discarded) {
        discarded++;
        discardedValue += price;
        wastedByCategory[product.categoryId] =
            (wastedByCategory[product.categoryId] ?? 0) + 1;
      }
    }

    String? topWastedCat;
    int topWastedCount = 0;
    for (final entry in wastedByCategory.entries) {
      if (entry.value > topWastedCount) {
        topWastedCat = entry.key;
        topWastedCount = entry.value;
      }
    }

    return HistoryInsights(
      totalConsumed: consumed,
      totalDiscarded: discarded,
      totalConsumedValue: consumedValue,
      totalDiscardedValue: discardedValue,
      topWastedCategoryId: topWastedCat,
      topWastedCategoryCount: topWastedCount,
    );
  }
}
