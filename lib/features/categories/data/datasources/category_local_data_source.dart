import 'package:drift/drift.dart';
import '../../../../core/database/app_database.dart';
import '../models/category_model.dart';

abstract class CategoryLocalDataSource {
  Future<List<CategoryModel>> getAllCategories();
  Stream<List<CategoryModel>> watchAllCategories();
  Future<CategoryModel?> getCategoryById(String id);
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
}

