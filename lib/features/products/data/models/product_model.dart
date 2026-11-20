import 'package:drift/drift.dart';
import '../../../../core/database/app_database.dart';
import '../../domain/entities/product.dart';

class ProductModel extends Product {
  const ProductModel({
    required super.id,
    required super.name,
    super.brand,
    required super.categoryId,
    super.imagePath,
    super.quantity,
    super.unit,
    super.storageLocation,
    super.purchaseDate,
    super.expiryDate,
    super.openedDate,
    super.paoValue,
    super.paoUnit,
    super.notes,
    super.lifecycleStatus,
    super.purchasePrice,
    required super.createdAt,
    required super.updatedAt,
    super.consumedAt,
    super.discardedAt,
    super.discardReason,
  });

  factory ProductModel.fromEntity(Product product) {
    return ProductModel(
      id: product.id,
      name: product.name,
      brand: product.brand,
      categoryId: product.categoryId,
      imagePath: product.imagePath,
      quantity: product.quantity,
      unit: product.unit,
      storageLocation: product.storageLocation,
      purchaseDate: product.purchaseDate,
      expiryDate: product.expiryDate,
      openedDate: product.openedDate,
      paoValue: product.paoValue,
      paoUnit: product.paoUnit,
      notes: product.notes,
      lifecycleStatus: product.lifecycleStatus,
      purchasePrice: product.purchasePrice,
      createdAt: product.createdAt,
      updatedAt: product.updatedAt,
      consumedAt: product.consumedAt,
      discardedAt: product.discardedAt,
      discardReason: product.discardReason,
    );
  }

  factory ProductModel.fromEntry(ProductEntry entry) {
    return ProductModel(
      id: entry.id,
      name: entry.name,
      brand: entry.brand,
      categoryId: entry.categoryId,
      imagePath: entry.imagePath,
      quantity: entry.quantity,
      unit: entry.unit,
      storageLocation: entry.storageLocation,
      purchaseDate: entry.purchaseDate,
      expiryDate: entry.expiryDate,
      openedDate: entry.openedDate,
      paoValue: entry.paoValue,
      paoUnit: entry.paoUnit,
      notes: entry.notes,
      lifecycleStatus: entry.lifecycleStatus,
      purchasePrice: entry.purchasePrice,
      createdAt: entry.createdAt,
      updatedAt: entry.updatedAt,
      consumedAt: entry.consumedAt,
      discardedAt: entry.discardedAt,
      discardReason: entry.discardReason,
    );
  }

  ProductsCompanion toCompanion() {
    return ProductsCompanion(
      id: Value(id),
      name: Value(name),
      brand: Value(brand),
      categoryId: Value(categoryId),
      imagePath: Value(imagePath),
      quantity: Value(quantity),
      unit: Value(unit),
      storageLocation: Value(storageLocation),
      purchaseDate: Value(purchaseDate),
      expiryDate: Value(expiryDate),
      openedDate: Value(openedDate),
      paoValue: Value(paoValue),
      paoUnit: Value(paoUnit),
      notes: Value(notes),
      lifecycleStatus: Value(lifecycleStatus),
      purchasePrice: Value(purchasePrice),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      consumedAt: Value(consumedAt),
      discardedAt: Value(discardedAt),
      discardReason: Value(discardReason),
    );
  }
}
