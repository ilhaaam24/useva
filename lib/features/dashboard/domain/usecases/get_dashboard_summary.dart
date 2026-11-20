import '../entities/dashboard_summary.dart';
import '../repositories/dashboard_repository.dart';

class GetDashboardSummary {
  final DashboardRepository repository;

  const GetDashboardSummary(this.repository);

  Future<DashboardSummary> call({
    String? categoryId,
    DateTime? now,
  }) {
    return repository.getDashboardSummary(
      categoryId: categoryId,
      now: now,
    );
  }
}

