import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/core/database/app_database.dart';
import 'package:useva/features/products/data/datasources/product_event_local_data_source.dart';
import 'package:useva/features/products/data/datasources/product_local_data_source.dart';
import 'package:useva/features/products/data/models/product_event_model.dart';
import 'package:useva/features/products/data/models/product_model.dart';

void main() {
  late AppDatabase db;
  late ProductLocalDataSourceImpl productDataSource;
  late ProductEventLocalDataSourceImpl eventDataSource;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    productDataSource = ProductLocalDataSourceImpl(db);
    eventDataSource = ProductEventLocalDataSourceImpl(db);
  });

  tearDown(() async {
    await db.close();
  });

  final now = DateTime(2026, 11, 18);
  final testProduct = ProductModel(
    id: 'prod_event_test',
    name: 'Shampoo',
    categoryId: 'cat_personal_care',
    lifecycleStatus: LifecycleStatus.stored,
    createdAt: now,
    updatedAt: now,
  );

  test('insertEvent and getEventsForProduct returns correct events in descending order', () async {
    await productDataSource.insertProduct(testProduct);

    final event1 = ProductEventModel(
      id: 'evt_1',
      productId: 'prod_event_test',
      eventType: EventType.created,
      eventDate: now,
      note: 'Produk ditambahkan',
    );
    final event2 = ProductEventModel(
      id: 'evt_2',
      productId: 'prod_event_test',
      eventType: EventType.updated,
      eventDate: now.add(const Duration(hours: 1)),
      note: 'Produk diperbarui',
    );

    await eventDataSource.insertEvent(event1);
    await eventDataSource.insertEvent(event2);

    final results = await eventDataSource.getEventsForProduct('prod_event_test');

    expect(results.length, 2);
    expect(results.first.id, 'evt_2');
    expect(results.first.eventType, EventType.updated);
    expect(results.last.id, 'evt_1');
    expect(results.last.eventType, EventType.created);
  });

  test('watchEventsForProduct emits updated list on new event', () async {
    await productDataSource.insertProduct(testProduct);

    final stream = eventDataSource.watchEventsForProduct('prod_event_test');

    expectLater(
      stream,
      emitsInOrder([
        isEmpty,
        hasLength(1),
      ]),
    );

    await eventDataSource.insertEvent(
      ProductEventModel(
        id: 'evt_1',
        productId: 'prod_event_test',
        eventType: EventType.created,
        eventDate: now,
      ),
    );
  });
}

