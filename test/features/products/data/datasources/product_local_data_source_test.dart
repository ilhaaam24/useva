import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/core/database/app_database.dart';
import 'package:useva/features/products/data/datasources/product_local_data_source.dart';
import 'package:useva/features/products/data/models/product_model.dart';

void main() {
  late AppDatabase db;
  late ProductLocalDataSourceImpl dataSource;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    dataSource = ProductLocalDataSourceImpl(db);
  });

  tearDown(() async {
    await db.close();
  });

  final now = DateTime(2026, 11, 18);
  final testProduct1 = ProductModel(
    id: 'prod_1',
    name: 'Milk',
    categoryId: 'cat_food_beverage',
    lifecycleStatus: LifecycleStatus.stored,
    createdAt: now,
    updatedAt: now,
  );

  final testProduct2 = ProductModel(
    id: 'prod_2',
    name: 'Face Serum',
    categoryId: 'cat_skincare_beauty',
    lifecycleStatus: LifecycleStatus.inUse,
    createdAt: now.add(const Duration(minutes: 5)),
    updatedAt: now.add(const Duration(minutes: 5)),
  );

  final testProduct3 = ProductModel(
    id: 'prod_3',
    name: 'Old Detergent',
    categoryId: 'cat_household',
    lifecycleStatus: LifecycleStatus.consumed,
    createdAt: now.add(const Duration(minutes: 10)),
    updatedAt: now.add(const Duration(minutes: 10)),
  );

  test('insert and getProductById returns correct product', () async {
    await dataSource.insertProduct(testProduct1);

    final retrieved = await dataSource.getProductById('prod_1');
    expect(retrieved, isNotNull);
    expect(retrieved?.id, equals('prod_1'));
    expect(retrieved?.name, equals('Milk'));
    expect(retrieved?.lifecycleStatus, equals(LifecycleStatus.stored));
  });

  test('getAllProducts returns all products ordered by createdAt desc', () async {
    await dataSource.insertProduct(testProduct1);
    await dataSource.insertProduct(testProduct2);
    await dataSource.insertProduct(testProduct3);

    final all = await dataSource.getAllProducts();
    expect(all.length, equals(3));
    expect(all.first.id, equals('prod_3'));
  });

  test('getActiveProducts returns only stored and in_use products', () async {
    await dataSource.insertProduct(testProduct1);
    await dataSource.insertProduct(testProduct2);
    await dataSource.insertProduct(testProduct3); // consumed

    final active = await dataSource.getActiveProducts();
    expect(active.length, equals(2));
    final ids = active.map((p) => p.id).toList();
    expect(ids, containsAll(['prod_1', 'prod_2']));
    expect(ids, isNot(contains('prod_3')));
  });

  test('updateProduct updates product successfully', () async {
    await dataSource.insertProduct(testProduct1);

    final updated = testProduct1.copyWith(
      name: 'Organic Milk',
      lifecycleStatus: LifecycleStatus.inUse,
    );
    await dataSource.updateProduct(ProductModel.fromEntity(updated));

    final retrieved = await dataSource.getProductById('prod_1');
    expect(retrieved?.name, equals('Organic Milk'));
    expect(retrieved?.lifecycleStatus, equals(LifecycleStatus.inUse));
  });

  test('deleteProduct deletes product successfully', () async {
    await dataSource.insertProduct(testProduct1);
    await dataSource.deleteProduct('prod_1');

    final retrieved = await dataSource.getProductById('prod_1');
    expect(retrieved, isNull);
  });

  test('searchActiveProducts performs case-insensitive SQL LIKE search on active products only', () async {
    await dataSource.insertProduct(testProduct1); // Milk (stored)
    await dataSource.insertProduct(testProduct2); // Face Serum (inUse)
    await dataSource.insertProduct(testProduct3); // Old Detergent (consumed)

    final serumMatches = await dataSource.searchActiveProducts('serum');
    expect(serumMatches.length, 1);
    expect(serumMatches.first.id, 'prod_2');

    // Consumed product must not match active search
    final consumedMatches = await dataSource.searchActiveProducts('detergent');
    expect(consumedMatches, isEmpty);
  });
}

