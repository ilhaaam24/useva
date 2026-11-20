import '../entities/dashboard_product_item.dart';
import '../repositories/dashboard_repository.dart';

class GetUpcomingProducts {
  final DashboardRepository repository;

  const GetUpcomingProducts(this.repository);

  Future<List<DashboardProductItem>> call({
    String? categoryId,
    int days = 7,
    DateTime? now,
  }) {
    return repository.getUpcomingProducts(
      categoryId: categoryId,
      days: days,
      now: now,
    );
  }
}

