import 'package:equatable/equatable.dart';
import '../../../categories/domain/entities/category.dart';
import '../../domain/entities/shopping_list_item.dart';

abstract class ShoppingListState extends Equatable {
  const ShoppingListState();

  @override
  List<Object?> get props => [];
}

class ShoppingListLoading extends ShoppingListState {
  const ShoppingListLoading();
}

class ShoppingListEmpty extends ShoppingListState {
  final List<Category> categories;

  const ShoppingListEmpty({this.categories = const []});

  @override
  List<Object?> get props => [categories];
}

class ShoppingListLoaded extends ShoppingListState {
  final List<ShoppingListItem> items;
  final List<Category> categories;
  final Map<String, Category> categoriesMap;

  const ShoppingListLoaded({
    required this.items,
    required this.categories,
    required this.categoriesMap,
  });

  List<ShoppingListItem> get uncheckedItems =>
      items.where((i) => !i.isChecked).toList();

  List<ShoppingListItem> get checkedItems =>
      items.where((i) => i.isChecked).toList();

  @override
  List<Object?> get props => [items, categories, categoriesMap];
}

class ShoppingListError extends ShoppingListState {
  final String message;

  const ShoppingListError(this.message);

  @override
  List<Object?> get props => [message];
}

