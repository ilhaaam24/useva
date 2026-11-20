import 'package:drift/drift.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/database/app_database.dart';
import '../models/product_model.dart';

abstract class ProductLocalDataSource {
  Future<List<ProductModel>> getAllProducts();
  Stream<List<ProductModel>> watchAllProducts();
  Future<List<ProductModel>> getActiveProducts();
  Stream<List<ProductModel>> watchActiveProducts();
  Future<List<ProductModel>> getHistoryProducts();
  Stream<List<ProductModel>> watchHistoryProducts();
  Future<List<ProductModel>> searchActiveProducts(String query);
  Future<ProductModel?> getProductById(String id);
  Stream<ProductModel?> watchProductById(String id);
  Future<void> insertProduct(ProductModel product);
  Future<void> updateProduct(ProductModel product);
  Future<void> deleteProduct(String id);
}

class ProductLocalDataSourceImpl implements ProductLocalDataSource {
  final AppDatabase db;

  ProductLocalDataSourceImpl(this.db);

  @override
  Future<List<ProductModel>> getAllProducts() async {
    final query = db.select(db.products)
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    final entries = await query.get();
    return entries.map(ProductModel.fromEntry).toList();
  }

  @override
  Stream<List<ProductModel>> watchAllProducts() {
    final query = db.select(db.products)
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    return query
        .watch()
        .map((entries) => entries.map(ProductModel.fromEntry).toList());
  }

  @override
  Future<List<ProductModel>> getActiveProducts() async {
    final query = db.select(db.products)
      ..where(
        (t) => t.lifecycleStatus.isInValues([
          LifecycleStatus.stored,
          LifecycleStatus.inUse,
        ]),
      )
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    final entries = await query.get();
    return entries.map(ProductModel.fromEntry).toList();
  }

  @override
  Stream<List<ProductModel>> watchActiveProducts() {
    final query = db.select(db.products)
      ..where(
        (t) => t.lifecycleStatus.isInValues([
          LifecycleStatus.stored,
          LifecycleStatus.inUse,
        ]),
      )
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    return query
        .watch()
        .map((entries) => entries.map(ProductModel.fromEntry).toList());
  }

  @override
  Future<List<ProductModel>> getHistoryProducts() async {
    final query = db.select(db.products)
      ..where(
        (t) => t.lifecycleStatus.isInValues([
          LifecycleStatus.consumed,
          LifecycleStatus.discarded,
        ]),
      )
      ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]);
    final entries = await query.get();
    return entries.map(ProductModel.fromEntry).toList();
  }

  @override
  Stream<List<ProductModel>> watchHistoryProducts() {
    final query = db.select(db.products)
      ..where(
        (t) => t.lifecycleStatus.isInValues([
          LifecycleStatus.consumed,
          LifecycleStatus.discarded,
        ]),
      )
      ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]);
    return query
        .watch()
        .map((entries) => entries.map(ProductModel.fromEntry).toList());
  }

  @override
  Future<List<ProductModel>> searchActiveProducts(String queryText) async {
    final trimmed = queryText.trim().toLowerCase();
    if (trimmed.isEmpty) {
      return getActiveProducts();
    }
    final pattern = '%$trimmed%';
    final query = db.select(db.products)
      ..where(
        (t) =>
            t.lifecycleStatus.isInValues([
              LifecycleStatus.stored,
              LifecycleStatus.inUse,
            ]) &
            (t.name.lower().like(pattern) |
                t.brand.lower().like(pattern) |
                t.storageLocation.lower().like(pattern)),
      )
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    final entries = await query.get();
    return entries.map(ProductModel.fromEntry).toList();
  }

  @override
  Future<ProductModel?> getProductById(String id) async {
    final query = db.select(db.products)..where((t) => t.id.equals(id));
    final entry = await query.getSingleOrNull();
    return entry != null ? ProductModel.fromEntry(entry) : null;
  }

  @override
  Stream<ProductModel?> watchProductById(String id) {
    final query = db.select(db.products)..where((t) => t.id.equals(id));
    return query
        .watchSingleOrNull()
        .map((entry) => entry != null ? ProductModel.fromEntry(entry) : null);
  }

  @override
  Future<void> insertProduct(ProductModel product) async {
    await db.into(db.products).insert(product.toCompanion());
  }

  @override
  Future<void> updateProduct(ProductModel product) async {
    await db.update(db.products).replace(product.toCompanion());
  }

  @override
  Future<void> deleteProduct(String id) async {
    await (db.delete(db.reminderSettings)
          ..where((t) => t.productId.equals(id)))
        .go();
    await (db.delete(db.productEvents)..where((t) => t.productId.equals(id)))
        .go();
    await (db.delete(db.products)..where((t) => t.id.equals(id))).go();
  }
}
