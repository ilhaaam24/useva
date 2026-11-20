import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/core/database/app_database.dart';
import 'package:useva/features/products/domain/entities/product.dart';
import 'package:useva/features/shopping_list/data/datasources/shopping_list_local_data_source.dart';
import 'package:useva/features/shopping_list/data/repositories/shopping_list_repository_impl.dart';
import 'package:useva/features/shopping_list/domain/usecases/add_to_shopping_list.dart';
import 'package:useva/features/shopping_list/domain/usecases/create_product_from_shopping_item.dart';
import 'package:useva/features/shopping_list/domain/usecases/get_shopping_list.dart';
import 'package:useva/features/shopping_list/domain/usecases/remove_shopping_item.dart';
import 'package:useva/features/shopping_list/domain/usecases/toggle_shopping_item.dart';

void main() {
  late AppDatabase db;
  late ShoppingListRepositoryImpl repository;
  late AddToShoppingList addToShoppingList;
  late GetShoppingList getShoppingList;
  late ToggleShoppingItem toggleShoppingItem;
  late RemoveShoppingItem removeShoppingItem;
  late CreateProductFromShoppingItem createProductFromShoppingItem;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    final dataSource = ShoppingListLocalDataSourceImpl(db);
    repository = ShoppingListRepositoryImpl(dataSource);
    addToShoppingList = AddToShoppingList(repository);
    getShoppingList = GetShoppingList(repository);
    toggleShoppingItem = ToggleShoppingItem(repository);
    removeShoppingItem = RemoveShoppingItem(repository);
    createProductFromShoppingItem = CreateProductFromShoppingItem();
  });

  tearDown(() async {
    await db.close();
  });

  test('AddToShoppingList adds manual item and validates non-empty name',
      () async {
    expect(
      () => addToShoppingList(name: '   ', categoryId: 'cat_food_beverage'),
      throwsArgumentError,
    );

    final added = await addToShoppingList(
      name: 'Susu Oat',
      categoryId: 'cat_food_beverage',
      brand: 'Oatside',
      quantity: 2,
      unit: 'L',
    );

    expect(added.name, equals('Susu Oat'));
    expect(added.brand, equals('Oatside'));
    expect(added.isChecked, isFalse);

    final items = await getShoppingList();
    expect(items.length, equals(1));
    expect(items.first.id, equals(added.id));
  });

  test('AddToShoppingList.fromProduct copies product metadata and links sourceProductId',
      () async {
    final product = Product(
      id: 'prod_source_1',
      name: 'Sunscreen SPF50',
      brand: 'Azarine',
      categoryId: 'cat_skincare_beauty',
      quantity: 1,
      unit: 'tube',
      lifecycleStatus: LifecycleStatus.consumed,
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 2, 1),
    );

    final item = await addToShoppingList.fromProduct(product);
    expect(item.name, equals('Sunscreen SPF50'));
    expect(item.brand, equals('Azarine'));
    expect(item.categoryId, equals('cat_skincare_beauty'));
    expect(item.sourceProductId, equals('prod_source_1'));
    expect(item.quantity, equals(1));
    expect(item.unit, equals('tube'));
  });

  test('ToggleShoppingItem flips checked state and sorts unchecked before checked',
      () async {
    final item1 = await addToShoppingList(
      name: 'Item Pertama',
      categoryId: 'cat_other',
    );
    final item2 = await addToShoppingList(
      name: 'Item Kedua',
      categoryId: 'cat_other',
    );

    final toggled = await toggleShoppingItem(item2);
    expect(toggled.isChecked, isTrue);

    final items = await getShoppingList();
    expect(items.first.id, equals(item1.id));
    expect(items.last.id, equals(item2.id));
    expect(items.last.isChecked, isTrue);
  });

  test('RemoveShoppingItem deletes item and CreateProductFromShoppingItem pre-fills without dates',
      () async {
    final item = await addToShoppingList(
      name: 'Cleansing Oil',
      brand: 'Hada Labo',
      categoryId: 'cat_skincare_beauty',
      quantity: 1,
      unit: 'botol',
    );

    final draft = createProductFromShoppingItem(item);
    expect(draft.name, equals('Cleansing Oil'));
    expect(draft.brand, equals('Hada Labo'));
    expect(draft.categoryId, equals('cat_skincare_beauty'));
    expect(draft.quantity, equals(1));
    expect(draft.unit, equals('botol'));
    expect(draft.purchaseDate, isNull);
    expect(draft.expiryDate, isNull);
    expect(draft.openedDate, isNull);
    expect(draft.lifecycleStatus, equals(LifecycleStatus.stored));

    await removeShoppingItem(item.id);
    expect(await getShoppingList(), isEmpty);
  });
}

