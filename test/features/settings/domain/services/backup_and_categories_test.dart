import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/core/database/app_database.dart';
import 'package:useva/core/utils/app_date_formatter.dart';
import 'package:useva/features/categories/data/datasources/category_local_data_source.dart';
import 'package:useva/features/categories/data/repositories/category_repository_impl.dart';
import 'package:useva/features/categories/domain/usecases/delete_category.dart';
import 'package:useva/features/categories/domain/usecases/save_category.dart';
import 'package:useva/features/products/data/datasources/product_local_data_source.dart';
import 'package:useva/features/products/data/repositories/product_repository_impl.dart';
import 'package:useva/features/products/domain/entities/product.dart';
import 'package:useva/features/settings/domain/services/backup_service.dart';
import 'package:useva/features/settings/presentation/bloc/theme_cubit.dart';
import 'package:useva/features/shopping_list/data/datasources/shopping_list_local_data_source.dart';
import 'package:useva/features/shopping_list/data/repositories/shopping_list_repository_impl.dart';
import 'package:useva/features/shopping_list/domain/usecases/add_to_shopping_list.dart';
import 'package:useva/features/templates/data/datasources/product_template_local_data_source.dart';
import 'package:useva/features/templates/data/repositories/product_template_repository_impl.dart';
import 'package:useva/features/templates/domain/usecases/save_as_template.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  test('BackupService exports and restores full database cleanly into a fresh DB',
      () async {
    final sourceDb = AppDatabase(NativeDatabase.memory());
    final targetDb = AppDatabase(NativeDatabase.memory());
    addTearDown(() async {
      await sourceDb.close();
      await targetDb.close();
    });

    final catRepo = CategoryRepositoryImpl(CategoryLocalDataSourceImpl(sourceDb));
    final saveCategory = SaveCategory(catRepo);
    final customCat = await saveCategory(
      name: 'Obat & Vitamin',
      icon: 'medical_services',
    );

    final prodRepo = ProductRepositoryImpl(ProductLocalDataSourceImpl(sourceDb));
    final product = Product(
      id: 'prod_backup_1',
      name: 'Vitamin D3 1000 IU',
      brand: 'Blackmores',
      categoryId: customCat.id,
      quantity: 30,
      unit: 'kapsul',
      expiryDate: DateTime(2027, 8, 15),
      lifecycleStatus: LifecycleStatus.inUse,
      createdAt: DateTime(2026, 11, 1),
      updatedAt: DateTime(2026, 11, 1),
    );
    await prodRepo.addProduct(product);

    final templateRepo = ProductTemplateRepositoryImpl(
      ProductTemplateLocalDataSourceImpl(sourceDb),
    );
    await SaveAsTemplate(templateRepo)(product);

    final shoppingRepo = ShoppingListRepositoryImpl(
      ShoppingListLocalDataSourceImpl(sourceDb),
    );
    await AddToShoppingList(shoppingRepo).fromProduct(product);

    // Export JSON from sourceDb
    final sourceBackup = BackupService(sourceDb);
    final jsonText = await sourceBackup.exportToJson();
    expect(jsonText, contains('Vitamin D3 1000 IU'));
    expect(jsonText, contains('Obat & Vitamin'));

    // Restore into clean targetDb
    final targetBackup = BackupService(targetDb);
    final result = await targetBackup.importFromJson(jsonText);
    expect(result.categoriesImported, greaterThanOrEqualTo(6));
    expect(result.productsImported, equals(1));
    expect(result.templatesImported, equals(1));
    expect(result.shoppingItemsImported, equals(1));

    final targetProdRepo =
        ProductRepositoryImpl(ProductLocalDataSourceImpl(targetDb));
    final restored = await targetProdRepo.getProductById('prod_backup_1');
    expect(restored?.name, equals('Vitamin D3 1000 IU'));
    expect(restored?.categoryId, equals(customCat.id));

    // Invalid JSON throws FormatException
    expect(
      () => targetBackup.importFromJson('{"invalid": true}'),
      throwsFormatException,
    );
  });

  test('DeleteCategory reassigns products to cat_other and blocks deleting default categories',
      () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() async => await db.close());

    final catRepo = CategoryRepositoryImpl(CategoryLocalDataSourceImpl(db));
    final prodRepo = ProductRepositoryImpl(ProductLocalDataSourceImpl(db));
    final saveCategory = SaveCategory(catRepo);
    final deleteCategory = DeleteCategory(catRepo);

    final custom = await saveCategory(name: 'Kebutuhan Bayi', icon: 'category');
    await prodRepo.addProduct(
      Product(
        id: 'p_baby_1',
        name: 'Lotion Bayi',
        categoryId: custom.id,
        createdAt: DateTime(2026, 11, 1),
        updatedAt: DateTime(2026, 11, 1),
      ),
    );

    // Deleting default category must throw
    expect(
      () => deleteCategory('cat_food_beverage'),
      throwsArgumentError,
    );

    // Deleting custom category moves referencing products to 'cat_other'
    await deleteCategory(custom.id);
    final remaining = await catRepo.getCategoryById(custom.id);
    expect(remaining, isNull);

    final updatedProduct = await prodRepo.getProductById('p_baby_1');
    expect(updatedProduct?.categoryId, equals('cat_other'));
  });

  test('ThemeCubit switches ThemeMode and AppDateFormatter formats Indonesian dates',
      () async {
    final cubit = ThemeCubit();
    expect(cubit.state, equals(ThemeMode.system));
    cubit.setAppThemeMode(AppThemeMode.dark);
    expect(cubit.state, equals(ThemeMode.dark));
    cubit.setAppThemeMode(AppThemeMode.light);
    expect(cubit.state, equals(ThemeMode.light));
    await cubit.close();

    await AppDateFormatter.initialize();
    expect(AppDateFormatter.long(DateTime(2026, 5, 20)), equals('20 Mei 2026'));
    expect(AppDateFormatter.short(DateTime(2026, 8, 15)), equals('15 Agu 2026'));
  });
}

