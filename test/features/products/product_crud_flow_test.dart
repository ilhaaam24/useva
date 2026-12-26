import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:useva/core/database/app_database.dart';
import 'package:useva/core/di/injection_container.dart' as di;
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
    'Full Sprint 3 Flow: Add Product -> View Detail -> Edit Product -> Delete Product',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const UsevaApp());
      await tester.pumpAndSettle();

      // 1. Navigate to My Products tab
      final myProductsTab = find.text('My Products');
      expect(myProductsTab, findsOneWidget);
      await tester.tap(myProductsTab);
      await tester.pumpAndSettle();

      // 2. Tap "Add Product"
      final addFirstButton = find.text('Add Product');
      expect(addFirstButton, findsOneWidget);
      await tester.tap(addFirstButton);
      await tester.pumpAndSettle();

      // 3. Fill and submit Add Product form
      final nameField = find.byKey(const Key('product_name_field'));
      await tester.enterText(nameField, 'Facial Foam');

      final brandField = find.byKey(const Key('product_brand_field'));
      await tester.enterText(brandField, 'Senka');

      final saveButton = find.text('Save Product');
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      // 4. Verify product in list
      expect(find.text('Facial Foam'), findsOneWidget);
      expect(find.text('Senka'), findsOneWidget);

      // 5. Open Product Detail
      await tester.tap(find.text('Facial Foam'));
      await tester.pumpAndSettle();

      expect(find.text('Product Details'), findsOneWidget);
      expect(find.text('Facial Foam'), findsOneWidget);

      // 6. Tap Edit (either Cupertino 'Edit' or Material edit icon)
      final editButton = find.byTooltip('Edit Product');
      final cupertinoEdit = find.text('Edit');
      if (editButton.evaluate().isNotEmpty) {
        await tester.tap(editButton);
      } else {
        await tester.tap(cupertinoEdit);
      }
      await tester.pumpAndSettle();

      // 7. Verify Edit screen opened and modify name
      expect(find.text('Edit Product'), findsOneWidget);
      final editNameField = find.byKey(const Key('edit_product_name_field'));
      await tester.enterText(editNameField, 'Facial Foam Perfect Whip');

      // 8. Save changes
      final updateButton = find.text('Save Changes');
      await tester.tap(updateButton);
      await tester.pumpAndSettle();

      // 9. Verify updated in Product Detail
      expect(find.text('Facial Foam Perfect Whip'), findsWidgets);

      // 10. Delete the product
      final deleteButton = find.byKey(const Key('delete_product_button')).first;
      await tester.tap(deleteButton);
      await tester.pumpAndSettle();

      // 11. Confirm dialog appears and tap 'Delete'
      expect(find.text('Delete Product'), findsWidgets);
      final confirmDialogDeleteButton = find.text('Delete');
      await tester.tap(confirmDialogDeleteButton);
      await tester.pumpAndSettle();

      // 12. Verify product is deleted and empty state or absence of product in list
      expect(find.text('Facial Foam Perfect Whip'), findsNothing);

      // Cleanly unmount widgets and pump zero duration to flush Drift's stream cleanup timer
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 4));
      await tester.pump();
    },
  );
}
