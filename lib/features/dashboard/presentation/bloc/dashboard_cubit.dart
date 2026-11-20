import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../categories/domain/usecases/get_categories.dart';
import '../../domain/entities/dashboard_product_item.dart';
import '../../domain/repositories/dashboard_repository.dart';
import '../../domain/usecases/get_attention_products.dart';
import '../../domain/usecases/get_dashboard_summary.dart';
import '../../domain/usecases/get_upcoming_products.dart';
import 'dashboard_state.dart';

class DashboardCubit extends Cubit<DashboardState> {
  final DashboardRepository dashboardRepository;
  final GetDashboardSummary getDashboardSummary;
  final GetAttentionProducts getAttentionProducts;
  final GetUpcomingProducts getUpcomingProducts;
  final GetCategories getCategories;

  StreamSubscription<List<DashboardProductItem>>? _subscription;
  List<DashboardProductItem> _allActiveItems = const [];
  List<Category> _categories = const [];
  String? _selectedCategoryId;

  DashboardCubit({
    required this.dashboardRepository,
    required this.getDashboardSummary,
    required this.getAttentionProducts,
    required this.getUpcomingProducts,
    required this.getCategories,
  }) : super(const DashboardLoading());

  Future<void> loadDashboard({DateTime? now}) async {
    emit(const DashboardLoading());
    await _subscription?.cancel();

    try {
      _categories = await getCategories();
    } catch (_) {
      _categories = const [];
    }

    _subscription = dashboardRepository
        .watchPrioritizedActiveProducts(now: now)
        .listen(
      (items) {
        _allActiveItems = items;
        _emitComputedState();
      },
      onError: (error) {
        emit(DashboardError('Gagal memuat dashboard: $error'));
      },
    );
  }

  void selectCategory(String? categoryId) {
    _selectedCategoryId = categoryId;
    if (_allActiveItems.isEmpty && state is DashboardEmpty) {
      return;
    }
    _emitComputedState();
  }

  void _emitComputedState() {
    if (_allActiveItems.isEmpty) {
      emit(const DashboardEmpty());
      return;
    }

    final filteredItems =
        (_selectedCategoryId == null || _selectedCategoryId!.isEmpty)
            ? _allActiveItems
            : _allActiveItems
                .where((item) => item.product.categoryId == _selectedCategoryId)
                .toList();

    final summary = dashboardRepository.computeSummary(filteredItems);
    final attention = filteredItems
        .where((item) => item.needsImmediateAttention)
        .toList();
    final overdue = filteredItems.where((item) => item.isOverdue).toList();
    final upcoming =
        filteredItems.where((item) => item.isUpcomingWithin(7)).toList();

    final recent = List<DashboardProductItem>.from(filteredItems)
      ..sort(
        (a, b) => b.product.createdAt.compareTo(a.product.createdAt),
      );

    emit(
      DashboardLoaded(
        summary: summary,
        attentionProducts: attention,
        overdueProducts: overdue,
        upcomingProducts: upcoming,
        recentProducts: recent.take(5).toList(),
        categories: _categories,
        selectedCategoryId: _selectedCategoryId,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}

