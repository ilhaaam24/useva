import 'package:uuid/uuid.dart';
import '../entities/category.dart';
import '../repositories/category_repository.dart';

class SaveCategory {
  final CategoryRepository repository;
  final Uuid uuid;

  SaveCategory(this.repository, {Uuid? uuid}) : uuid = uuid ?? const Uuid();

  Future<Category> call({
    String? id,
    required String name,
    String? icon,
    bool isDefault = false,
    DateTime? createdAt,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Nama kategori tidak boleh kosong.');
    }

    final category = Category(
      id: id ?? 'cat_${uuid.v4()}',
      name: trimmed,
      icon: icon ?? 'category',
      isDefault: isDefault,
      createdAt: createdAt ?? DateTime.now(),
    );

    await repository.saveCategory(category);
    return category;
  }
}

