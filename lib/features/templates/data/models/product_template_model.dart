import 'package:drift/drift.dart';
import '../../../../core/database/app_database.dart';
import '../../domain/entities/product_template.dart';

class ProductTemplateModel extends ProductTemplate {
  const ProductTemplateModel({
    required super.id,
    required super.name,
    super.brand,
    required super.categoryId,
    super.imagePath,
    super.unit,
    super.storageLocation,
    super.paoValue,
    super.paoUnit,
    required super.createdAt,
    required super.updatedAt,
  });

  factory ProductTemplateModel.fromEntity(ProductTemplate entity) {
    return ProductTemplateModel(
      id: entity.id,
      name: entity.name,
      brand: entity.brand,
      categoryId: entity.categoryId,
      imagePath: entity.imagePath,
      unit: entity.unit,
      storageLocation: entity.storageLocation,
      paoValue: entity.paoValue,
      paoUnit: entity.paoUnit,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }

  factory ProductTemplateModel.fromEntry(ProductTemplateEntry entry) {
    return ProductTemplateModel(
      id: entry.id,
      name: entry.name,
      brand: entry.brand,
      categoryId: entry.categoryId,
      imagePath: entry.imagePath,
      unit: entry.unit,
      storageLocation: entry.storageLocation,
      paoValue: entry.paoValue,
      paoUnit: entry.paoUnit,
      createdAt: entry.createdAt,
      updatedAt: entry.updatedAt,
    );
  }

  ProductTemplatesCompanion toCompanion() {
    return ProductTemplatesCompanion(
      id: Value(id),
      name: Value(name),
      brand: Value(brand),
      categoryId: Value(categoryId),
      imagePath: Value(imagePath),
      unit: Value(unit),
      storageLocation: Value(storageLocation),
      paoValue: Value(paoValue),
      paoUnit: Value(paoUnit),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }
}

