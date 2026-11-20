import '../../../products/domain/entities/product.dart';
import '../entities/dashboard_product_item.dart';
import '../entities/dashboard_summary.dart';

abstract class DashboardRepository {
  Future<DashboardSummary> getDashboardSummary({
    String? categoryId,
    DateTime? now,
  });

  Future<List<DashboardProductItem>> getPrioritizedActiveProducts({
    String? categoryId,
    DateTime? now,
  });

  Stream<List<DashboardProductItem>> watchPrioritizedActiveProducts({
    String? categoryId,
    DateTime? now,
  });

  Future<List<DashboardProductItem>> getAttentionProducts({
    String? categoryId,
    DateTime? now,
  });

  Future<List<DashboardProductItem>> getUpcomingProducts({
    String? categoryId,
    int days = 7,
    DateTime? now,
  });

  Future<List<DashboardProductItem>> getRecentProducts({
    String? categoryId,
    int limit = 5,
    DateTime? now,
  });

  List<DashboardProductItem> buildPrioritizedItems(
    List<Product> products, {
    DateTime? now,
  });

  DashboardSummary computeSummary(List<DashboardProductItem> items);
}

