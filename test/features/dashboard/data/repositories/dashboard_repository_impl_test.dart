import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/features/dashboard/data/repositories/dashboard_repository_impl.dart';
import 'package:useva/features/dashboard/domain/usecases/get_attention_products.dart';
import 'package:useva/features/dashboard/domain/usecases/get_dashboard_summary.dart';
import 'package:useva/features/dashboard/domain/usecases/get_upcoming_products.dart';
import 'package:useva/features/products/domain/entities/product.dart';
import 'package:useva/features/products/domain/repositories/product_repository.dart';
import 'package:useva/features/products/domain/services/date_calculation_service.dart';

class MockProductRepository extends Mock implements ProductRepository {}

void main() {
  late MockProductRepository mockProductRepository;
  late DashboardRepositoryImpl repository;
  late GetDashboardSummary getDashboardSummary;
  late GetAttentionProducts getAttentionProducts;
  late GetUpcomingProducts getUpcomingProducts;

  final referenceNow = DateTime(2026, 11, 20);

  Product makeProduct({
    required String id,
    required String name,
    String categoryId = 'cat_food_beverage',
    LifecycleStatus status = LifecycleStatus.stored,
    DateTime? expiryDate,
    DateTime? openedDate,
    int? paoValue,
    PaoUnit? paoUnit,
    DateTime? createdAt,
  }) {
    final created = createdAt ?? DateTime(2026, 11, 1);
    return Product(
      id: id,
      name: name,
      categoryId: categoryId,
      lifecycleStatus: status,
      expiryDate: expiryDate,
      openedDate: openedDate,
      paoValue: paoValue,
      paoUnit: paoUnit,
      createdAt: created,
      updatedAt: created,
    );
  }

  setUp(() {
    mockProductRepository = MockProductRepository();
    repository = DashboardRepositoryImpl(
      productRepository: mockProductRepository,
      dateCalculationService: const DateCalculationService(),
    );
    getDashboardSummary = GetDashboardSummary(repository);
    getAttentionProducts = GetAttentionProducts(repository);
    getUpcomingProducts = GetUpcomingProducts(repository);
  });

  // =========================================================================
  // Task 5.13: Unit tests for dashboard priority sorting
  // (1) Overdue -> (2) Today -> (3) Closest future -> (4) Undated
  // =========================================================================
  group('Dashboard priority sorting (Task 5.8 & 5.13)', () {
    test('sorts strictly: overdue -> today -> closest future -> undated', () {
      final undatedOld = makeProduct(
        id: 'undated_old',
        name: 'Tisu',
        createdAt: DateTime(2026, 10, 1),
      );
      final undatedNew = makeProduct(
        id: 'undated_new',
        name: 'Spons',
        createdAt: DateTime(2026, 11, 15),
      );
      final farFuture = makeProduct(
        id: 'far_future',
        name: 'Beras',
        expiryDate: DateTime(2027, 1, 1),
      );
      final soon5Days = makeProduct(
        id: 'soon_5',
        name: 'Yogurt',
        expiryDate: DateTime(2026, 11, 25),
      );
      final soon2DaysPao = makeProduct(
        id: 'soon_2_pao',
        name: 'Serum',
        status: LifecycleStatus.inUse,
        openedDate: DateTime(2026, 5, 22),
        paoValue: 6,
        paoUnit: PaoUnit.month, // ends 22 Nov 2026 (+2 days)
      );
      final todayPao = makeProduct(
        id: 'today_pao',
        name: 'Toner',
        status: LifecycleStatus.inUse,
        openedDate: DateTime(2026, 5, 20),
        paoValue: 6,
        paoUnit: PaoUnit.month, // ends 20 Nov 2026 (0 days)
      );
      final todayExp = makeProduct(
        id: 'today_exp',
        name: 'Roti Tawar',
        expiryDate: DateTime(2026, 11, 20), // 0 days
      );
      final overdue2Days = makeProduct(
        id: 'overdue_2',
        name: 'Susu Segar',
        expiryDate: DateTime(2026, 11, 18), // -2 days
      );
      final overdue10Days = makeProduct(
        id: 'overdue_10',
        name: 'Jus Jeruk',
        expiryDate: DateTime(2026, 11, 10), // -10 days
      );

      final sorted = repository.buildPrioritizedItems(
        [
          undatedOld,
          farFuture,
          todayPao,
          soon5Days,
          overdue2Days,
          undatedNew,
          soon2DaysPao,
          todayExp,
          overdue10Days,
        ],
        now: referenceNow,
      );

      expect(
        sorted.map((e) => e.product.id).toList(),
        equals([
          'overdue_10', // Tier 1: -10 days
          'overdue_2', // Tier 1: -2 days
          'today_exp', // Tier 2: 0 days (EXP before PAO)
          'today_pao', // Tier 2: 0 days (PAO)
          'soon_2_pao', // Tier 3: +2 days
          'soon_5', // Tier 3: +5 days
          'far_future', // Tier 3: +42 days
          'undated_new', // Tier 4: newer createdAt first
          'undated_old', // Tier 4: older createdAt
        ]),
      );
    });

    test('excludes consumed and discarded products from dashboard items', () {
      final active = makeProduct(
        id: 'active_1',
        name: 'Active Item',
        status: LifecycleStatus.inUse,
        expiryDate: DateTime(2026, 11, 22),
      );
      final consumed = makeProduct(
        id: 'consumed_1',
        name: 'Consumed Item',
        status: LifecycleStatus.consumed,
        expiryDate: DateTime(2026, 11, 10),
      );
      final discarded = makeProduct(
        id: 'discarded_1',
        name: 'Discarded Item',
        status: LifecycleStatus.discarded,
        expiryDate: DateTime(2026, 11, 10),
      );

      final items = repository.buildPrioritizedItems(
        [active, consumed, discarded],
        now: referenceNow,
      );

      expect(items.length, 1);
      expect(items.first.product.id, 'active_1');
    });
  });

  group('Dashboard use cases and summary calculation', () {
    test('GetDashboardSummary computes active, stored, inUse, overdue, today, upcoming counts', () async {
      final products = [
        makeProduct(
          id: 'p1',
          name: 'Expired Milk',
          status: LifecycleStatus.stored,
          expiryDate: DateTime(2026, 11, 18),
        ),
        makeProduct(
          id: 'p2',
          name: 'Today Toner',
          status: LifecycleStatus.inUse,
          openedDate: DateTime(2026, 5, 20),
          paoValue: 6,
          paoUnit: PaoUnit.month,
        ),
        makeProduct(
          id: 'p3',
          name: 'Soon Bread',
          status: LifecycleStatus.stored,
          expiryDate: DateTime(2026, 11, 24),
        ),
        makeProduct(
          id: 'p4',
          name: 'Safe Soap',
          status: LifecycleStatus.inUse,
          expiryDate: DateTime(2027, 5, 1),
        ),
      ];

      when(() => mockProductRepository.getActiveProducts())
          .thenAnswer((_) async => products);

      final summary = await getDashboardSummary(now: referenceNow);

      expect(summary.totalActive, 4);
      expect(summary.storedCount, 2);
      expect(summary.inUseCount, 2);
      expect(summary.overdueCount, 1);
      expect(summary.todayCount, 1);
      expect(summary.attentionCount, 2);
      expect(summary.upcomingCount, 1);
    });

    test('GetAttentionProducts returns only overdue and today items sorted by priority', () async {
      final products = [
        makeProduct(
          id: 'today',
          name: 'Roti',
          expiryDate: DateTime(2026, 11, 20),
        ),
        makeProduct(
          id: 'overdue',
          name: 'Susu',
          expiryDate: DateTime(2026, 11, 19),
        ),
        makeProduct(
          id: 'upcoming',
          name: 'Keju',
          expiryDate: DateTime(2026, 11, 23),
        ),
      ];

      when(() => mockProductRepository.getActiveProducts())
          .thenAnswer((_) async => products);

      final attention = await getAttentionProducts(now: referenceNow);

      expect(attention.map((e) => e.product.id).toList(), ['overdue', 'today']);
      expect(attention.first.statusLabel, 'Tanggal EXP telah terlewati');
      expect(attention.last.statusLabel, 'EXP berakhir hari ini');
    });

    test('GetUpcomingProducts returns only 1..7 day items and supports category filter', () async {
      final products = [
        makeProduct(
          id: 'food_soon',
          name: 'Keju',
          categoryId: 'cat_food_beverage',
          expiryDate: DateTime(2026, 11, 23),
        ),
        makeProduct(
          id: 'skin_soon',
          name: 'Sunscreen',
          categoryId: 'cat_skincare_beauty',
          expiryDate: DateTime(2026, 11, 22),
        ),
        makeProduct(
          id: 'food_far',
          name: 'Gula',
          categoryId: 'cat_food_beverage',
          expiryDate: DateTime(2026, 12, 20),
        ),
      ];

      when(() => mockProductRepository.getActiveProducts())
          .thenAnswer((_) async => products);

      final allUpcoming = await getUpcomingProducts(now: referenceNow);
      expect(
        allUpcoming.map((e) => e.product.id).toList(),
        ['skin_soon', 'food_soon'],
      );

      final foodOnly = await getUpcomingProducts(
        categoryId: 'cat_food_beverage',
        now: referenceNow,
      );
      expect(foodOnly.map((e) => e.product.id).toList(), ['food_soon']);
    });
  });
}

