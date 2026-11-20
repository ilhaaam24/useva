import 'package:uuid/uuid.dart';
import '../../../products/domain/entities/product.dart';
import '../entities/shopping_list_item.dart';
import '../repositories/shopping_list_repository.dart';

class AddToShoppingList {
  final ShoppingListRepository repository;
  final Uuid uuid;

  AddToShoppingList(this.repository, {Uuid? uuid}) : uuid = uuid ?? const Uuid();

  Future<ShoppingListItem> call({
    required String name,
    required String categoryId,
    String? brand,
    double? quantity,
    String? unit,
    String? sourceProductId,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('Nama item belanja tidak boleh kosong.');
    }

    final item = ShoppingListItem(
      id: uuid.v4(),
      name: trimmedName,
      brand: brand?.trim().isEmpty == true ? null : brand?.trim(),
      categoryId: categoryId,
      quantity: quantity,
      unit: unit?.trim().isEmpty == true ? null : unit?.trim(),
      isChecked: false,
      sourceProductId: sourceProductId,
      createdAt: DateTime.now(),
    );

    await repository.addItem(item);
    return item;
  }

  Future<ShoppingListItem> fromProduct(Product product) {
    return call(
      name: product.name,
      categoryId: product.categoryId,
      brand: product.brand,
      quantity: (product.quantity != null && product.quantity! > 0)
          ? product.quantity
          : 1,
      unit: product.unit,
      sourceProductId: product.id,
    );
  }
}

