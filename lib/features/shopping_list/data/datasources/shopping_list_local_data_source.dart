import 'package:drift/drift.dart';
import '../../../../core/database/app_database.dart';
import '../models/shopping_list_item_model.dart';

abstract class ShoppingListLocalDataSource {
  Future<List<ShoppingListItemModel>> getAllItems();
  Stream<List<ShoppingListItemModel>> watchAllItems();
  Future<void> upsertItem(ShoppingListItemModel item);
  Future<void> deleteItem(String id);
}

class ShoppingListLocalDataSourceImpl implements ShoppingListLocalDataSource {
  final AppDatabase db;

  ShoppingListLocalDataSourceImpl(this.db);

  @override
  Future<List<ShoppingListItemModel>> getAllItems() async {
    final entries = await (db.select(db.shoppingListItems)
          ..orderBy([
            (t) => OrderingTerm(expression: t.isChecked, mode: OrderingMode.asc),
            (t) =>
                OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
          ]))
        .get();
    return entries.map(ShoppingListItemModel.fromEntry).toList();
  }

  @override
  Stream<List<ShoppingListItemModel>> watchAllItems() {
    return (db.select(db.shoppingListItems)
          ..orderBy([
            (t) => OrderingTerm(expression: t.isChecked, mode: OrderingMode.asc),
            (t) =>
                OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
          ]))
        .watch()
        .map((entries) => entries.map(ShoppingListItemModel.fromEntry).toList());
  }

  @override
  Future<void> upsertItem(ShoppingListItemModel item) async {
    await db
        .into(db.shoppingListItems)
        .insertOnConflictUpdate(item.toCompanion());
  }

  @override
  Future<void> deleteItem(String id) async {
    await (db.delete(db.shoppingListItems)..where((t) => t.id.equals(id))).go();
  }
}

