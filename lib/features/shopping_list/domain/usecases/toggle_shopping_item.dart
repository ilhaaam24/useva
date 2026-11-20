import '../entities/shopping_list_item.dart';
import '../repositories/shopping_list_repository.dart';

class ToggleShoppingItem {
  final ShoppingListRepository repository;

  ToggleShoppingItem(this.repository);

  Future<ShoppingListItem> call(ShoppingListItem item) async {
    final updated = item.copyWith(isChecked: !item.isChecked);
    await repository.updateItem(updated);
    return updated;
  }
}

