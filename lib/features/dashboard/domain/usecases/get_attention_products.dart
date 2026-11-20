import '../entities/dashboard_product_item.dart';
import '../repositories/dashboard_repository.dart';

class GetAttentionProducts {
  final DashboardRepository repository;

  const GetAttentionProducts(this.repository);

  Future<List<DashboardProductItem>> call({
    String? categoryId,
    DateTime? now,
  }) {
    return repository.getAttentionProducts(
      categoryId: categoryId,
      now: now,
    );
  }
}

