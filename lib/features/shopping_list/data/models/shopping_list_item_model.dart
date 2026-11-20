import 'package:drift/drift.dart';
import '../../../../core/database/app_database.dart';
import '../../domain/entities/shopping_list_item.dart';

class ShoppingListItemModel extends ShoppingListItem {
  const ShoppingListItemModel({
    required super.id,
    required super.name,
    super.brand,
    required super.categoryId,
    super.quantity,
    super.unit,
    super.isChecked,
    super.sourceProductId,
    required super.createdAt,
  });

  factory ShoppingListItemModel.fromEntity(ShoppingListItem entity) {
    return ShoppingListItemModel(
      id: entity.id,
      name: entity.name,
      brand: entity.brand,
      categoryId: entity.categoryId,
      quantity: entity.quantity,
      unit: entity.unit,
      isChecked: entity.isChecked,
      sourceProductId: entity.sourceProductId,
      createdAt: entity.createdAt,
    );
  }

  factory ShoppingListItemModel.fromEntry(ShoppingListItemEntry entry) {
    return ShoppingListItemModel(
      id: entry.id,
      name: entry.name,
      brand: entry.brand,
      categoryId: entry.categoryId,
      quantity: entry.quantity,
      unit: entry.unit,
      isChecked: entry.isChecked,
      sourceProductId: entry.sourceProductId,
      createdAt: entry.createdAt,
    );
  }

  ShoppingListItemsCompanion toCompanion() {
    return ShoppingListItemsCompanion(
      id: Value(id),
      name: Value(name),
      brand: Value(brand),
      categoryId: Value(categoryId),
      quantity: Value(quantity),
      unit: Value(unit),
      isChecked: Value(isChecked),
      sourceProductId: Value(sourceProductId),
      createdAt: Value(createdAt),
    );
  }
}

