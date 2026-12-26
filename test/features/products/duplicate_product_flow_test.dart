import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/core/database/app_database.dart';
import 'package:useva/core/di/injection_container.dart' as di;
import 'package:useva/features/products/domain/entities/product.dart';
import 'package:useva/features/products/domain/usecases/add_product.dart';
import 'package:useva/features/products/domain/usecases/get_active_products.dart';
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
    'Duplicate / New Batch copies product attributes with fresh dates and creates a new batch',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final now = DateTime(2026, 11, 22);
      await di.sl<AddProduct>()(
        Product(
          id: 'orig_batch_1',
          name: 'Susu Almond',
          brand: 'Almond Breeze',
          categoryId: 'cat_food_beverage',
          expiryDate: DateTime(2026, 12, 10),
          openedDate: DateTime(2026, 11, 20),
          paoValue: 1,
          paoUnit: PaoUnit.month,
          quantity: 1,
          unit: 'kotak',
          storageLocation: 'Kulkas',
          purchasePrice: 38000,
          lifecycleStatus: LifecycleStatus.inUse,
          createdAt: now,
          updatedAt: now,
        ),
      );

      await tester.pumpWidget(const UsevaApp());
      await tester.pumpAndSettle();

      // Open Product Detail from Dashboard
      await tester.tap(find.text('Susu Almond').first);
      await tester.pumpAndSettle();

      // Scroll to and tap Duplicate / Tambah Batch Baru
      final dupButton = find.byKey(const Key('duplicate_product_button'));
      await tester.scrollUntilVisible(dupButton, 300);
      await tester.pumpAndSettle();
      await tester.tap(dupButton);
      await tester.pumpAndSettle();

      // Verify AddProductScreen opened with duplicate banner & pre-filled fields
      expect(find.byKey(const Key('duplicate_prefill_banner')), findsOneWidget);
      expect(find.text('Susu Almond'), findsOneWidget);
      expect(find.text('Almond Breeze'), findsOneWidget);

      // Save new batch directly -> should create 2nd independent product as Stored
      await tester.tap(find.text('Save Product'));
      await tester.pumpAndSettle();

      final allActive = await di.sl<GetActiveProducts>()();
      expect(allActive.length, 2);

      final newBatch = allActive.firstWhere((p) => p.id != 'orig_batch_1');
      expect(newBatch.name, 'Susu Almond');
      expect(newBatch.brand, 'Almond Breeze');
      expect(newBatch.storageLocation, 'Kulkas');
      expect(newBatch.purchasePrice, 38000);
      expect(newBatch.paoValue, 1);
      expect(newBatch.lifecycleStatus, LifecycleStatus.stored);
      expect(newBatch.expiryDate, isNull);
      expect(newBatch.openedDate, isNull);

      // Clean up Drift stream timers
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 4));
      await tester.pump();
    },
  );
}

