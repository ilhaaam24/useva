import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/services/home_widget_sync_service.dart';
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
  final HomeWidgetSyncService? homeWidgetSyncService;

  StreamSubscription<List<DashboardProductItem>>? _subscription;
  List<DashboardProductItem> _allActiveItems = const [];
  List<Category> _categories = const [];
  String? _selectedCategoryId;
  DashboardMetricFilter _selectedMetricFilter = DashboardMetricFilter.all;

  DashboardCubit({
    required this.dashboardRepository,
    required this.getDashboardSummary,
    required this.getAttentionProducts,
    required this.getUpcomingProducts,
    required this.getCategories,
    this.homeWidgetSyncService,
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
        if (homeWidgetSyncService != null) {
          unawaited(homeWidgetSyncService!.syncPriorityProducts(items));
        }
        _emitComputedState();
      },
      onError: (error) {
        emit(DashboardError('Failed to load dashboard: $error'));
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

  void selectMetricFilter(DashboardMetricFilter filter) {
    if (_selectedMetricFilter == filter && filter != DashboardMetricFilter.all) {
      _selectedMetricFilter = DashboardMetricFilter.all;
    } else {
      _selectedMetricFilter = filter;
    }
    if (_allActiveItems.isEmpty && state is DashboardEmpty) {
      return;
    }
    _emitComputedState();
  }

  void clearFilters() {
    _selectedCategoryId = null;
    _selectedMetricFilter = DashboardMetricFilter.all;
    if (_allActiveItems.isEmpty && state is DashboardEmpty) {
      return;
    }
    _emitComputedState();
  }

  List<DashboardProductItem> _applyMetricFilter(
    List<DashboardProductItem> items,
  ) {
    switch (_selectedMetricFilter) {
      case DashboardMetricFilter.all:
        return items;
      case DashboardMetricFilter.stored:
        return items
            .where((i) => i.product.lifecycleStatus == LifecycleStatus.stored)
            .toList();
      case DashboardMetricFilter.inUse:
        return items
            .where((i) => i.product.lifecycleStatus == LifecycleStatus.inUse)
            .toList();
      case DashboardMetricFilter.attention:
        return items.where((i) => i.needsImmediateAttention).toList();
      case DashboardMetricFilter.upcoming:
        return items.where((i) => i.isUpcomingWithin(7)).toList();
    }
  }

  void _emitComputedState() {
    if (_allActiveItems.isEmpty) {
      emit(const DashboardEmpty());
      return;
    }

    final categoryFilteredItems =
        (_selectedCategoryId == null || _selectedCategoryId!.isEmpty)
            ? _allActiveItems
            : _allActiveItems
                .where((item) => item.product.categoryId == _selectedCategoryId)
                .toList();

    // Summary stays scoped to category so metric buttons remain visible & interactive
    final summary = dashboardRepository.computeSummary(categoryFilteredItems);

    final visibleItems = _applyMetricFilter(categoryFilteredItems);

    final attention = visibleItems
        .where((item) => item.needsImmediateAttention)
        .toList();
    final overdue = visibleItems.where((item) => item.isOverdue).toList();
    final upcoming =
        visibleItems.where((item) => item.isUpcomingWithin(7)).toList();

    final recent = List<DashboardProductItem>.from(visibleItems)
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
        selectedMetricFilter: _selectedMetricFilter,
      ),
    );
  }

  @override
  Future<void> close() {
    unawaited(_subscription?.cancel());
    return super.close();
  }
}
