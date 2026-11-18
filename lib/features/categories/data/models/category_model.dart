import 'package:drift/drift.dart';
import '../../../../core/database/app_database.dart';
import '../../domain/entities/category.dart';

class CategoryModel extends Category {
  const CategoryModel({
    required super.id,
    required super.name,
    super.icon,
    super.isDefault,
    required super.createdAt,
  });

  factory CategoryModel.fromEntity(Category category) {
    return CategoryModel(
      id: category.id,
      name: category.name,
      icon: category.icon,
      isDefault: category.isDefault,
      createdAt: category.createdAt,
    );
  }

  factory CategoryModel.fromEntry(CategoryEntry entry) {
    return CategoryModel(
      id: entry.id,
      name: entry.name,
      icon: entry.icon,
      isDefault: entry.isDefault,
      createdAt: entry.createdAt,
    );
  }

  CategoriesCompanion toCompanion() {
    return CategoriesCompanion(
      id: Value(id),
      name: Value(name),
      icon: Value(icon),
      isDefault: Value(isDefault),
      createdAt: Value(createdAt),
    );
  }
}

