import 'package:drift/drift.dart';
import '../../../../core/database/app_database.dart';
import '../models/product_template_model.dart';

abstract class ProductTemplateLocalDataSource {
  Future<List<ProductTemplateModel>> getAllTemplates();
  Stream<List<ProductTemplateModel>> watchAllTemplates();
  Future<ProductTemplateModel?> getTemplateById(String id);
  Future<void> upsertTemplate(ProductTemplateModel template);
  Future<void> deleteTemplate(String id);
}

class ProductTemplateLocalDataSourceImpl
    implements ProductTemplateLocalDataSource {
  final AppDatabase db;

  ProductTemplateLocalDataSourceImpl(this.db);

  @override
  Future<List<ProductTemplateModel>> getAllTemplates() async {
    final entries = await (db.select(db.productTemplates)
          ..orderBy([
            (t) => OrderingTerm(expression: t.updatedAt, mode: OrderingMode.desc),
            (t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc),
          ]))
        .get();
    return entries.map(ProductTemplateModel.fromEntry).toList();
  }

  @override
  Stream<List<ProductTemplateModel>> watchAllTemplates() {
    return (db.select(db.productTemplates)
          ..orderBy([
            (t) => OrderingTerm(expression: t.updatedAt, mode: OrderingMode.desc),
            (t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc),
          ]))
        .watch()
        .map((entries) => entries.map(ProductTemplateModel.fromEntry).toList());
  }

  @override
  Future<ProductTemplateModel?> getTemplateById(String id) async {
    final entry = await (db.select(db.productTemplates)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    return entry != null ? ProductTemplateModel.fromEntry(entry) : null;
  }

  @override
  Future<void> upsertTemplate(ProductTemplateModel template) async {
    await db
        .into(db.productTemplates)
        .insertOnConflictUpdate(template.toCompanion());
  }

  @override
  Future<void> deleteTemplate(String id) async {
    await (db.delete(db.productTemplates)..where((t) => t.id.equals(id))).go();
  }
}

