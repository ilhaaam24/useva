import 'package:drift/drift.dart';
import '../../../../core/database/app_database.dart';
import '../models/category_model.dart';

abstract class CategoryLocalDataSource {
  Future<List<CategoryModel>> getAllCategories();
  Stream<List<CategoryModel>> watchAllCategories();
  Future<CategoryModel?> getCategoryById(String id);
  Future<void> upsertCategory(CategoryModel category);
  Future<void> deleteCustomCategory(String id);
}

class CategoryLocalDataSourceImpl implements CategoryLocalDataSource {
  final AppDatabase db;

  CategoryLocalDataSourceImpl(this.db);

  @override
  Future<List<CategoryModel>> getAllCategories() async {
    final query = db.select(db.categories)
      ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]);
    final entries = await query.get();
    return entries.map(CategoryModel.fromEntry).toList();
  }

  @override
  Stream<List<CategoryModel>> watchAllCategories() {
    final query = db.select(db.categories)
      ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]);
    return query
        .watch()
        .map((entries) => entries.map(CategoryModel.fromEntry).toList());
  }

  @override
  Future<CategoryModel?> getCategoryById(String id) async {
    final query = db.select(db.categories)..where((t) => t.id.equals(id));
    final entry = await query.getSingleOrNull();
    return entry != null ? CategoryModel.fromEntry(entry) : null;
  }

  @override
  Future<void> upsertCategory(CategoryModel category) async {
    await db
        .into(db.categories)
        .insertOnConflictUpdate(category.toCompanion());
  }

  @override
  Future<void> deleteCustomCategory(String id) async {
    await db.transaction(() async {
      final existing = await getCategoryById(id);
      if (existing == null) return;
      if (existing.isDefault) {
        throw ArgumentError('Default categories cannot be deleted.');
      }

      // Safely reassign referencing rows to 'cat_other' so FK constraints remain valid
      await (db.update(db.products)..where((t) => t.categoryId.equals(id)))
          .write(const ProductsCompanion(categoryId: Value('cat_other')));
      await (db.update(db.productTemplates)
            ..where((t) => t.categoryId.equals(id)))
          .write(
        const ProductTemplatesCompanion(categoryId: Value('cat_other')),
      );
      await (db.update(db.shoppingListItems)
            ..where((t) => t.categoryId.equals(id)))
          .write(
        const ShoppingListItemsCompanion(categoryId: Value('cat_other')),
      );

      await (db.delete(db.categories)..where((t) => t.id.equals(id))).go();
    });
  }
}
