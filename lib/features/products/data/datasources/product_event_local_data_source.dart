import 'package:drift/drift.dart';
import '../../../../core/database/app_database.dart';
import '../models/product_event_model.dart';

abstract class ProductEventLocalDataSource {
  Future<void> insertEvent(ProductEventModel event);
  Future<List<ProductEventModel>> getEventsForProduct(String productId);
  Stream<List<ProductEventModel>> watchEventsForProduct(String productId);
}

class ProductEventLocalDataSourceImpl implements ProductEventLocalDataSource {
  final AppDatabase db;

  ProductEventLocalDataSourceImpl(this.db);

  @override
  Future<void> insertEvent(ProductEventModel event) async {
    await db.into(db.productEvents).insert(event.toCompanion());
  }

  @override
  Future<List<ProductEventModel>> getEventsForProduct(String productId) async {
    final query = db.select(db.productEvents)
      ..where((t) => t.productId.equals(productId))
      ..orderBy([(t) => OrderingTerm.desc(t.eventDate)]);
    final entries = await query.get();
    return entries.map(ProductEventModel.fromEntry).toList();
  }

  @override
  Stream<List<ProductEventModel>> watchEventsForProduct(String productId) {
    final query = db.select(db.productEvents)
      ..where((t) => t.productId.equals(productId))
      ..orderBy([(t) => OrderingTerm.desc(t.eventDate)]);
    return query
        .watch()
        .map((entries) => entries.map(ProductEventModel.fromEntry).toList());
  }
}

