import '../../../../core/constants/enums.dart';
import '../../../products/domain/entities/product.dart';
import '../../../products/domain/repositories/product_repository.dart';
import '../../../products/domain/services/date_calculation_service.dart';
import '../../domain/entities/dashboard_product_item.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../../domain/repositories/dashboard_repository.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  final ProductRepository productRepository;
  final DateCalculationService dateCalculationService;

  const DashboardRepositoryImpl({
    required this.productRepository,
    required this.dateCalculationService,
  });

  @override
  Future<DashboardSummary> getDashboardSummary({
    String? categoryId,
    DateTime? now,
  }) async {
    final items = await getPrioritizedActiveProducts(
      categoryId: categoryId,
      now: now,
    );
    return computeSummary(items);
  }

  @override
  Future<List<DashboardProductItem>> getPrioritizedActiveProducts({
    String? categoryId,
    DateTime? now,
  }) async {
    final activeProducts = await productRepository.getActiveProducts();
    final filtered = _filterByCategory(activeProducts, categoryId);
    return buildPrioritizedItems(filtered, now: now);
  }

  @override
  Stream<List<DashboardProductItem>> watchPrioritizedActiveProducts({
    String? categoryId,
    DateTime? now,
  }) {
    return productRepository.watchActiveProducts().map((activeProducts) {
      final filtered = _filterByCategory(activeProducts, categoryId);
      return buildPrioritizedItems(filtered, now: now);
    });
  }

  @override
  Future<List<DashboardProductItem>> getAttentionProducts({
    String? categoryId,
    DateTime? now,
  }) async {
    final items = await getPrioritizedActiveProducts(
      categoryId: categoryId,
      now: now,
    );
    return items.where((item) => item.needsImmediateAttention).toList();
  }

  @override
  Future<List<DashboardProductItem>> getUpcomingProducts({
    String? categoryId,
    int days = 7,
    DateTime? now,
  }) async {
    final items = await getPrioritizedActiveProducts(
      categoryId: categoryId,
      now: now,
    );
    return items.where((item) => item.isUpcomingWithin(days)).toList();
  }

  @override
  Future<List<DashboardProductItem>> getRecentProducts({
    String? categoryId,
    int limit = 5,
    DateTime? now,
  }) async {
    final activeProducts = await productRepository.getActiveProducts();
    final filtered = _filterByCategory(activeProducts, categoryId);
    final sortedByCreated = List<Product>.from(filtered)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return sortedByCreated
        .take(limit)
        .map((product) => _toDashboardItem(product, now: now))
        .toList();
  }

  @override
  List<DashboardProductItem> buildPrioritizedItems(
    List<Product> products, {
    DateTime? now,
  }) {
    final activeOnly = products.where((p) => p.isActive).toList();
    final items = activeOnly
        .map((product) => _toDashboardItem(product, now: now))
        .toList();
    items.sort(compareByPriority);
    return items;
  }

  @override
  DashboardSummary computeSummary(List<DashboardProductItem> items) {
    int stored = 0;
    int inUse = 0;
    int overdue = 0;
    int today = 0;
    int upcoming = 0;

    for (final item in items) {
      if (item.product.lifecycleStatus == LifecycleStatus.stored) {
        stored++;
      } else if (item.product.lifecycleStatus == LifecycleStatus.inUse) {
        inUse++;
      }

      if (item.isOverdue) {
        overdue++;
      } else if (item.isToday) {
        today++;
      } else if (item.isUpcomingWithin(DateCalculationService.defaultSoonThresholdDays)) {
        upcoming++;
      }
    }

    return DashboardSummary(
      totalActive: items.length,
      storedCount: stored,
      inUseCount: inUse,
      overdueCount: overdue,
      todayCount: today,
      upcomingCount: upcoming,
    );
  }

  /// Priority comparator (Sprint 5 Task 5.8):
  /// (1) Overdue (most overdue first)
  /// (2) Due today (EXP before PAO)
  /// (3) Closest upcoming/future date first
  /// (4) Undated / Others (most recently created first)
  static int compareByPriority(
    DashboardProductItem a,
    DashboardProductItem b,
  ) {
    final rankDiff = a.priorityRank.compareTo(b.priorityRank);
    if (rankDiff != 0) return rankDiff;

    if (a.daysRemaining != null && b.daysRemaining != null) {
      final daysDiff = a.daysRemaining!.compareTo(b.daysRemaining!);
      if (daysDiff != 0) return daysDiff;

      // Prefer EXP over PAO when both fall on the exact same day
      final typeDiff = _typeOrder(a.relevantDateType)
          .compareTo(_typeOrder(b.relevantDateType));
      if (typeDiff != 0) return typeDiff;
    } else {
      // Undated items: newest added first
      final createdDiff = b.product.createdAt.compareTo(a.product.createdAt);
      if (createdDiff != 0) return createdDiff;
    }

    return a.product.name.toLowerCase().compareTo(b.product.name.toLowerCase());
  }

  static int _typeOrder(ReminderDateType? type) {
    switch (type) {
      case ReminderDateType.expiry:
        return 0;
      case ReminderDateType.pao:
        return 1;
      case null:
        return 2;
    }
  }

  List<Product> _filterByCategory(List<Product> products, String? categoryId) {
    if (categoryId == null || categoryId.isEmpty) return products;
    return products.where((p) => p.categoryId == categoryId).toList();
  }

  DashboardProductItem _toDashboardItem(Product product, {DateTime? now}) {
    final relevantInfo = dateCalculationService.getRelevantDateInfo(product);
    final status = dateCalculationService.getDateStatus(product, now: now);
    final label = dateCalculationService.getDateStatusLabel(product, now: now);
    final days = relevantInfo != null
        ? dateCalculationService.daysUntil(relevantInfo.date, now: now)
        : null;

    return DashboardProductItem(
      product: product,
      relevantDate: relevantInfo?.date,
      relevantDateType: relevantInfo?.type,
      dateStatus: status,
      statusLabel: label,
      daysRemaining: days,
    );
  }
}

