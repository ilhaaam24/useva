import '../../domain/entities/shopping_list_item.dart';
import '../../domain/repositories/shopping_list_repository.dart';
import '../datasources/shopping_list_local_data_source.dart';
import '../models/shopping_list_item_model.dart';

class ShoppingListRepositoryImpl implements ShoppingListRepository {
  final ShoppingListLocalDataSource localDataSource;

  ShoppingListRepositoryImpl(this.localDataSource);

  @override
  Future<List<ShoppingListItem>> getItems() {
    return localDataSource.getAllItems();
  }

  @override
  Stream<List<ShoppingListItem>> watchItems() {
    return localDataSource.watchAllItems();
  }

  @override
  Future<void> addItem(ShoppingListItem item) {
    return localDataSource.upsertItem(ShoppingListItemModel.fromEntity(item));
  }

  @override
  Future<void> updateItem(ShoppingListItem item) {
    return localDataSource.upsertItem(ShoppingListItemModel.fromEntity(item));
  }

  @override
  Future<void> removeItem(String id) {
    return localDataSource.deleteItem(id);
  }
}

