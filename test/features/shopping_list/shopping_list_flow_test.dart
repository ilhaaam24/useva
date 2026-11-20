import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:useva/core/database/app_database.dart';
import 'package:useva/core/di/injection_container.dart' as di;
import 'package:useva/features/products/domain/usecases/get_active_products.dart';
import 'package:useva/features/products/presentation/bloc/add_product_cubit.dart';
import 'package:useva/features/products/presentation/bloc/add_product_state.dart';
import 'package:useva/features/shopping_list/domain/usecases/get_shopping_list.dart';
import 'package:useva/main.dart';

void main() {
  late AppDatabase testDb;

  setUp(() async {
    await di.sl.reset();
    testDb = AppDatabase(NativeDatabase.memory());
    di.sl.registerLazySingleton<AppDatabase>(() => testDb);
    await di.init();
  });

  tearDown(() async {
    await testDb.close();
    await di.sl.reset();
  });

  testWidgets(
      'Sprint 12 Flow: consumed -> add to shopping list -> badge updates -> manual add & delete -> check -> create product',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    // Seed an active product
    final addCubit = di.sl<AddProductCubit>();
    await addCubit.submitProduct(
      name: 'Sunscreen Gel',
      brand: 'Azarine',
      categoryId: 'cat_skincare_beauty',
      quantity: 1,
      unit: 'tube',
    );
    expect(addCubit.state, isA<AddProductSuccess>());
    await addCubit.close();

    await tester.pumpWidget(const UsevaApp());
    await tester.pumpAndSettle();

    // Initially no shopping badge
    expect(find.byKey(const Key('nav_shopping_badge')), findsNothing);

    // 1. Go to My Products -> open Sunscreen Gel -> Mark Consumed + check "Tambah ke Shopping List?"
    await tester.tap(find.text('My Products'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sunscreen Gel'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('mark_as_consumed_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add_to_shopping_list_checkbox')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tandai Habis').last);
    await tester.pumpAndSettle();

    // Return to shell -> verify Shopping List nav badge shows "1"
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('nav_shopping_badge')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('nav_shopping_badge')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );

    // 2. Open Shopping List tab ("Belanja")
    await tester.tap(find.text('Belanja'));
    await tester.pumpAndSettle();
    expect(find.text('Perlu Dibeli'), findsOneWidget);
    expect(find.text('Sunscreen Gel'), findsOneWidget);

    // 3. Add manual item ("Susu Oat") -> badge becomes "2"
    // Let the previous SnackBar dismiss before tapping bottom-right FAB
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('shopping_add_item_button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('shopping_item_name_input')),
      'Susu Oat',
    );
    await tester.tap(find.byKey(const Key('confirm_add_shopping_item_button')));
    await tester.pumpAndSettle();

    expect(find.text('Susu Oat'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('nav_shopping_badge')),
        matching: find.text('2'),
      ),
      findsOneWidget,
    );

    // Delete manual item "Susu Oat"
    final itemsNow = await di.sl<GetShoppingList>()();
    final oatItem = itemsNow.firstWhere((i) => i.name == 'Susu Oat');
    final sunscreenItem = itemsNow.firstWhere((i) => i.name == 'Sunscreen Gel');

    await tester.tap(find.byKey(Key('shopping_delete_${oatItem.id}')));
    await tester.pumpAndSettle();
    expect(find.text('Susu Oat'), findsNothing);

    // 4. Check "Sunscreen Gel" -> moves to "Sudah Dibeli" & reveals "Buat Produk Baru"
    await tester.tap(find.byKey(Key('shopping_checkbox_${sunscreenItem.id}')));
    await tester.pumpAndSettle();

    expect(find.text('Sudah Dibeli'), findsOneWidget);
    final createBtn =
        find.byKey(Key('create_product_from_shopping_${sunscreenItem.id}'));
    expect(createBtn, findsOneWidget);

    // 5. Tap "Buat Produk Baru" -> opens AddProductScreen pre-filled with empty dates
    await tester.tap(createBtn);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('shopping_prefill_banner')), findsOneWidget);
    expect(find.text('Sunscreen Gel'), findsOneWidget);
    expect(find.text('Azarine'), findsOneWidget);
    expect(find.text('Belum dibuka (Status: Stored)'), findsOneWidget);

    // Save the newly purchased product
    await tester.tap(find.text('Simpan Produk'));
    await tester.pumpAndSettle();

    // New active product created AND purchased item cleared from Shopping List
    final activeProducts = await di.sl<GetActiveProducts>()();
    expect(activeProducts.length, equals(1));
    expect(activeProducts.first.name, equals('Sunscreen Gel'));

    expect(find.byKey(const Key('shopping_list_empty_state')), findsOneWidget);
    expect(find.byKey(const Key('nav_shopping_badge')), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 4));
    await tester.pump();
  });
}

