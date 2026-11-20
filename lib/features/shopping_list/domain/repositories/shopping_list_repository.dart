import '../entities/shopping_list_item.dart';

abstract class ShoppingListRepository {
  Future<List<ShoppingListItem>> getItems();
  Stream<List<ShoppingListItem>> watchItems();
  Future<void> addItem(ShoppingListItem item);
  Future<void> updateItem(ShoppingListItem item);
  Future<void> removeItem(String id);
}

