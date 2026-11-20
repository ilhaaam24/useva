import '../repositories/shopping_list_repository.dart';

class RemoveShoppingItem {
  final ShoppingListRepository repository;

  RemoveShoppingItem(this.repository);

  Future<void> call(String id) {
    return repository.removeItem(id);
  }
}

