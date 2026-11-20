import 'package:equatable/equatable.dart';
import '../../../categories/domain/entities/category.dart';
import '../../domain/entities/dashboard_product_item.dart';
import '../../domain/entities/dashboard_summary.dart';

enum DashboardMetricFilter {
  all,
  stored,
  inUse,
  attention,
  upcoming;

  String get displayLabel {
    switch (this) {
      case DashboardMetricFilter.all:
        return 'Semua Aktif';
      case DashboardMetricFilter.stored:
        return 'Stored';
      case DashboardMetricFilter.inUse:
        return 'In Use';
      case DashboardMetricFilter.attention:
        return 'Perlu Perhatian';
      case DashboardMetricFilter.upcoming:
        return 'Dalam 7 Hari';
    }
  }
}

abstract class DashboardState extends Equatable {
  const DashboardState();

  @override
  List<Object?> get props => [];
}

class DashboardLoading extends DashboardState {
  const DashboardLoading();
}

class DashboardEmpty extends DashboardState {
  const DashboardEmpty();
}

class DashboardLoaded extends DashboardState {
  final DashboardSummary summary;
  final List<DashboardProductItem> attentionProducts;
  final List<DashboardProductItem> overdueProducts;
  final List<DashboardProductItem> upcomingProducts;
  final List<DashboardProductItem> recentProducts;
  final List<Category> categories;
  final String? selectedCategoryId;
  final DashboardMetricFilter selectedMetricFilter;

  const DashboardLoaded({
    required this.summary,
    required this.attentionProducts,
    required this.overdueProducts,
    required this.upcomingProducts,
    required this.recentProducts,
    required this.categories,
    this.selectedCategoryId,
    this.selectedMetricFilter = DashboardMetricFilter.all,
  });

  bool get isCategoryFilterActive =>
      selectedCategoryId != null && selectedCategoryId!.isNotEmpty;

  bool get isMetricFilterActive =>
      selectedMetricFilter != DashboardMetricFilter.all;

  bool get hasAttentionOrUpcoming =>
      attentionProducts.isNotEmpty || upcomingProducts.isNotEmpty;

  bool get hasAnyVisibleProducts =>
      attentionProducts.isNotEmpty ||
      upcomingProducts.isNotEmpty ||
      recentProducts.isNotEmpty;

  @override
  List<Object?> get props => [
        summary,
        attentionProducts,
        overdueProducts,
        upcomingProducts,
        recentProducts,
        categories,
        selectedCategoryId,
        selectedMetricFilter,
      ];
}

class DashboardError extends DashboardState {
  final String message;

  const DashboardError(this.message);

  @override
  List<Object?> get props => [message];
}
