import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../categories/domain/usecases/get_categories.dart';
import '../../domain/entities/shopping_list_item.dart';
import '../../domain/usecases/add_to_shopping_list.dart';
import '../../domain/usecases/get_shopping_list.dart';
import '../../domain/usecases/remove_shopping_item.dart';
import '../../domain/usecases/toggle_shopping_item.dart';
import 'shopping_list_state.dart';

class ShoppingListCubit extends Cubit<ShoppingListState> {
  final GetShoppingList getShoppingList;
  final AddToShoppingList addToShoppingList;
  final ToggleShoppingItem toggleShoppingItem;
  final RemoveShoppingItem removeShoppingItem;
  final GetCategories getCategories;

  StreamSubscription<List<ShoppingListItem>>? _subscription;
  List<Category> _categories = const [];
  Map<String, Category> _categoriesMap = const {};

  ShoppingListCubit({
    required this.getShoppingList,
    required this.addToShoppingList,
    required this.toggleShoppingItem,
    required this.removeShoppingItem,
    required this.getCategories,
  }) : super(const ShoppingListLoading());

  Future<void> loadShoppingList() async {
    emit(const ShoppingListLoading());
    unawaited(_subscription?.cancel());

    try {
      _categories = await getCategories();
      _categoriesMap = {for (final c in _categories) c.id: c};
    } catch (_) {
      _categories = const [];
      _categoriesMap = const {};
    }

    _subscription = getShoppingList.watch().listen(
      (items) {
        if (items.isEmpty) {
          emit(ShoppingListEmpty(categories: _categories));
        } else {
          emit(
            ShoppingListLoaded(
              items: items,
              categories: _categories,
              categoriesMap: _categoriesMap,
            ),
          );
        }
      },
      onError: (error) {
        emit(ShoppingListError('Failed to load shopping list: $error'));
      },
    );
  }

  Future<void> addManualItem({
    required String name,
    required String categoryId,
    String? brand,
    double? quantity,
    String? unit,
  }) async {
    try {
      await addToShoppingList(
        name: name,
        categoryId: categoryId,
        brand: brand,
        quantity: quantity,
        unit: unit,
      );
    } catch (e) {
      emit(ShoppingListError('Failed to add shopping item: $e'));
    }
  }

  Future<void> toggleItem(ShoppingListItem item) async {
    try {
      await toggleShoppingItem(item);
    } catch (e) {
      emit(ShoppingListError('Failed to update item status: $e'));
    }
  }

  Future<void> deleteItem(String id) async {
    try {
      await removeShoppingItem(id);
    } catch (e) {
      emit(ShoppingListError('Failed to delete shopping item: $e'));
    }
  }

  @override
  Future<void> close() {
    unawaited(_subscription?.cancel());
    return super.close();
  }
}

