import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/core/database/app_database.dart';
import 'package:useva/features/calendar/domain/usecases/get_products_by_date_range.dart';
import 'package:useva/features/products/data/datasources/product_local_data_source.dart';
import 'package:useva/features/products/data/repositories/product_repository_impl.dart';
import 'package:useva/features/products/domain/entities/product.dart';

void main() {
  late AppDatabase db;
  late ProductRepositoryImpl productRepository;
  late GetProductsByDateRange getProductsByDateRange;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    productRepository = ProductRepositoryImpl(ProductLocalDataSourceImpl(db));
    getProductsByDateRange = GetProductsByDateRange(
      productRepository: productRepository,
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('returns separate EXP and PAO events within date range and excludes inactive or out-of-range products',
      () async {
    // Product with BOTH EXP (Nov 10) and PAO (opened May 20 + 6M = Nov 20) in Nov 2026
    await productRepository.addProduct(
      Product(
        id: 'p_both',
        name: 'Serum Vitamin C',
        categoryId: 'cat_skincare_beauty',
        expiryDate: DateTime(2026, 11, 10),
        openedDate: DateTime(2026, 5, 20),
        paoValue: 6,
        paoUnit: PaoUnit.month,
        lifecycleStatus: LifecycleStatus.inUse,
        createdAt: DateTime(2026, 5, 1),
        updatedAt: DateTime(2026, 5, 20),
      ),
    );

    // Product with EXP out of range (Dec 2026)
    await productRepository.addProduct(
      Product(
        id: 'p_dec',
        name: 'Susu Desember',
        categoryId: 'cat_food_beverage',
        expiryDate: DateTime(2026, 12, 5),
        lifecycleStatus: LifecycleStatus.stored,
        createdAt: DateTime(2026, 11, 1),
        updatedAt: DateTime(2026, 11, 1),
      ),
    );

    // Consumed product in Nov 2026 (must be excluded)
    await productRepository.addProduct(
      Product(
        id: 'p_consumed',
        name: 'Toner Habis',
        categoryId: 'cat_skincare_beauty',
        expiryDate: DateTime(2026, 11, 15),
        lifecycleStatus: LifecycleStatus.consumed,
        consumedAt: DateTime(2026, 11, 2),
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 11, 2),
      ),
    );

    final events = await getProductsByDateRange(
      start: DateTime(2026, 11, 1),
      end: DateTime(2026, 11, 30),
      now: DateTime(2026, 11, 5),
    );

    expect(events.keys.length, equals(2));
    expect(events[DateTime(2026, 11, 10)]?.length, equals(1));
    expect(
      events[DateTime(2026, 11, 10)]!.first.dateType,
      equals(ReminderDateType.expiry),
    );
    expect(events[DateTime(2026, 11, 20)]?.length, equals(1));
    expect(
      events[DateTime(2026, 11, 20)]!.first.dateType,
      equals(ReminderDateType.pao),
    );
    expect(events[DateTime(2026, 11, 15)], isNull);
    expect(events[DateTime(2026, 12, 5)], isNull);
  });
}

