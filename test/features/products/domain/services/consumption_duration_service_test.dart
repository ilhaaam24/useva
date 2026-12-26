import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/core/database/app_database.dart';
import 'package:useva/features/products/data/datasources/product_event_local_data_source.dart';
import 'package:useva/features/products/data/datasources/product_local_data_source.dart';
import 'package:useva/features/products/data/repositories/product_event_repository_impl.dart';
import 'package:useva/features/products/data/repositories/product_repository_impl.dart';
import 'package:useva/features/products/domain/entities/product.dart';
import 'package:useva/features/products/domain/services/consumption_duration_service.dart';
import 'package:useva/features/products/domain/usecases/decrease_product_quantity.dart';
import 'package:useva/features/products/domain/usecases/mark_product_as_discarded.dart';

void main() {
  const durationService = ConsumptionDurationService();

  group('ConsumptionDurationService (Task 11.7)', () {
    test('prefers openedDate over purchaseDate when both are present', () {
      final product = Product(
        id: 'p1',
        name: 'Serum C',
        categoryId: 'cat_skincare_beauty',
        purchaseDate: DateTime(2026, 1, 1),
        openedDate: DateTime(2026, 2, 1),
        consumedAt: DateTime(2026, 2, 15),
        lifecycleStatus: LifecycleStatus.consumed,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 2, 15),
      );

      final result = durationService.calculate(product);
      expect(result, isNotNull);
      expect(result!.totalDays, equals(14));
      expect(result.fromOpenedDate, isTrue);
      expect(durationService.formatDuration(product), equals('14 days'));
      expect(
        durationService.formatUsageLabel(product),
        equals('Usage duration: 14 days (since opened)'),
      );
    });

    test('falls back to purchaseDate when openedDate is null', () {
      final product = Product(
        id: 'p2',
        name: 'Susu Oat',
        categoryId: 'cat_food_beverage',
        purchaseDate: DateTime(2026, 3, 1),
        consumedAt: DateTime(2026, 5, 5), // 65 days -> 2 bulan 5 hari
        lifecycleStatus: LifecycleStatus.consumed,
        createdAt: DateTime(2026, 3, 1),
        updatedAt: DateTime(2026, 5, 5),
      );

      final result = durationService.calculate(product);
      expect(result, isNotNull);
      expect(result!.totalDays, equals(65));
      expect(result.fromOpenedDate, isFalse);
      expect(
        durationService.formatUsageLabel(product),
        equals('Usage duration: 2 months 5 days (since purchased)'),
      );
    });

    test(
      'formats same-day, exact months, years, and year+months correctly',
      () {
        expect(durationService.formatDays(0), equals('Less than 1 day'));
        expect(durationService.formatDays(1), equals('1 day'));
        expect(durationService.formatDays(30), equals('1 month'));
        expect(durationService.formatDays(45), equals('1 month 15 days'));
        expect(durationService.formatDays(365), equals('1 year'));
        expect(durationService.formatDays(430), equals('1 year 2 months'));
      },
    );

    test(
      'returns null when consumedAt or start dates are missing or invalid',
      () {
        final noConsumedAt = Product(
          id: 'p3',
          name: 'Unfinished',
          categoryId: 'cat_other',
          openedDate: DateTime(2026, 1, 1),
          lifecycleStatus: LifecycleStatus.inUse,
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
        );
        expect(durationService.calculate(noConsumedAt), isNull);

        final noStartDate = Product(
          id: 'p4',
          name: 'No Start',
          categoryId: 'cat_other',
          consumedAt: DateTime(2026, 5, 1),
          lifecycleStatus: LifecycleStatus.consumed,
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 5, 1),
        );
        expect(durationService.calculate(noStartDate), isNull);

        final negativeRange = Product(
          id: 'p5',
          name: 'Backdated',
          categoryId: 'cat_other',
          openedDate: DateTime(2026, 5, 10),
          consumedAt: DateTime(2026, 5, 1),
          lifecycleStatus: LifecycleStatus.consumed,
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 5, 1),
        );
        expect(durationService.calculate(negativeRange), isNull);
      },
    );
  });

  group('DecreaseProductQuantity & MarkProductAsDiscarded with reason', () {
    late AppDatabase db;
    late ProductRepositoryImpl productRepo;
    late ProductEventRepositoryImpl eventRepo;
    late DecreaseProductQuantity decreaseQuantity;
    late MarkProductAsDiscarded markDiscarded;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      productRepo = ProductRepositoryImpl(ProductLocalDataSourceImpl(db));
      eventRepo = ProductEventRepositoryImpl(
        ProductEventLocalDataSourceImpl(db),
      );
      decreaseQuantity = DecreaseProductQuantity(
        productRepository: productRepo,
        productEventRepository: eventRepo,
      );
      markDiscarded = MarkProductAsDiscarded(
        productRepository: productRepo,
        productEventRepository: eventRepo,
      );
    });

    tearDown(() async {
      await db.close();
    });

    test(
      'decreases quantity in DB and logs updated event with remaining count',
      () async {
        final product = Product(
          id: 'prod_qty_1',
          name: 'Sheet Mask',
          categoryId: 'cat_skincare_beauty',
          quantity: 5,
          unit: 'pcs',
          lifecycleStatus: LifecycleStatus.inUse,
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
        );
        await productRepo.addProduct(product);

        final updated = await decreaseQuantity(product, usedAmount: 2);
        expect(updated.quantity, equals(3));

        final fromDb = await productRepo.getProductById('prod_qty_1');
        expect(fromDb?.quantity, equals(3));

        final events = await eventRepo.getEventsForProduct('prod_qty_1');
        expect(events.length, equals(1));
        expect(events.first.eventType, equals(EventType.updated));
        expect(
          events.first.note,
          equals('Quantity decreased by 2 pcs (3 pcs remaining)'),
        );
      },
    );

    test('rejects invalid decrease amounts', () async {
      final product = Product(
        id: 'prod_qty_2',
        name: 'Kopi Bubuk',
        categoryId: 'cat_food_beverage',
        quantity: 2,
        unit: 'pack',
        lifecycleStatus: LifecycleStatus.stored,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );

      expect(
        () => decreaseQuantity(product, usedAmount: 0),
        throwsArgumentError,
      );
      expect(
        () => decreaseQuantity(product, usedAmount: 3),
        throwsArgumentError,
      );
    });

    test(
      'MarkProductAsDiscarded saves discardReason in DB and event note',
      () async {
        final product = Product(
          id: 'prod_disc_1',
          name: 'Susu Basi',
          categoryId: 'cat_food_beverage',
          lifecycleStatus: LifecycleStatus.inUse,
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
        );
        await productRepo.addProduct(product);

        final discarded = await markDiscarded(
          product,
          reason: DiscardReason.damaged,
        );
        expect(discarded.discardReason, equals(DiscardReason.damaged));

        final fromDb = await productRepo.getProductById('prod_disc_1');
        expect(fromDb?.discardReason, equals(DiscardReason.damaged));

        final events = await eventRepo.getEventsForProduct('prod_disc_1');
        expect(events.first.note, contains('Damaged'));
      },
    );
  });
}
