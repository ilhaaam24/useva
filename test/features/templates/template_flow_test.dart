import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/core/database/app_database.dart';
import 'package:useva/core/di/injection_container.dart' as di;
import 'package:useva/features/products/domain/usecases/get_active_products.dart';
import 'package:useva/features/products/presentation/bloc/add_product_cubit.dart';
import 'package:useva/features/products/presentation/bloc/add_product_state.dart';
import 'package:useva/features/templates/domain/usecases/get_templates.dart';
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
    'Sprint 10 Flow: save template -> pick from Template List -> pre-filled form with empty dates -> create product & Add Again from Consumed',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // Seed an initial product WITH dates via AddProductCubit
      final addCubit = di.sl<AddProductCubit>();
      await addCubit.submitProduct(
        name: 'Serum Niacinamide',
        brand: 'Somethinc',
        categoryId: 'cat_skincare_beauty',
        unit: 'ml',
        storageLocation: 'Meja Rias',
        paoValue: 12,
        paoUnit: PaoUnit.month,
        purchaseDate: DateTime(2026, 1, 5),
        expiryDate: DateTime(2027, 8, 15),
        openedDate: DateTime(2026, 2, 10),
      );
      expect(addCubit.state, isA<AddProductSuccess>());
      await addCubit.close();

      await tester.pumpWidget(const UsevaApp());
      await tester.pumpAndSettle();

      // 1. Go to My Products tab & open Product Detail
      await tester.tap(find.text('My Products'));
      await tester.pumpAndSettle();
      expect(find.text('Serum Niacinamide'), findsOneWidget);

      await tester.tap(find.text('Serum Niacinamide'));
      await tester.pumpAndSettle();

      // 2. Tap "Simpan sebagai Template" (Task 10.4)
      final saveTemplateBtn = find.byKey(const Key('save_as_template_button'));
      await tester.ensureVisible(saveTemplateBtn);
      await tester.pumpAndSettle();
      await tester.tap(saveTemplateBtn);
      await tester.pumpAndSettle();

      final templates = await di.sl<GetTemplates>()();
      expect(templates.length, equals(1));
      expect(templates.first.name, equals('Serum Niacinamide'));
      expect(templates.first.brand, equals('Somethinc'));
      expect(templates.first.paoValue, equals(12));

      // 3. Navigate back to My Products & open Template List bottom sheet (Task 10.5)
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('products_templates_button')));
      await tester.pumpAndSettle();

      final sheetFinder = find.byKey(const Key('template_list_sheet'));
      expect(sheetFinder, findsOneWidget);
      expect(
        find.descendant(
          of: sheetFinder,
          matching: find.text('Template Produk'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheetFinder, matching: find.text('Somethinc')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheetFinder, matching: find.text('PAO 12M')),
        findsOneWidget,
      );

      // 4. Tap the template -> opens AddProductScreen pre-filled with empty dates (Task 10.6)
      await tester.tap(find.byKey(Key('template_item_${templates.first.id}')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('template_prefill_banner')), findsOneWidget);
      expect(
        find.textContaining('Silakan isi atau konfirmasi tanggal'),
        findsOneWidget,
      );
      expect(find.text('Serum Niacinamide'), findsOneWidget);
      expect(find.text('Somethinc'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      // Original dates (15 Aug 2027, 10 Feb 2026) MUST NOT be carried over
      expect(find.text('15 Aug 2027'), findsNothing);
      expect(find.text('10 Feb 2026'), findsNothing);
      expect(find.text('Belum dibuka (Status: Stored)'), findsOneWidget);

      // Save the new product from template
      await tester.tap(find.text('Simpan Produk'));
      await tester.pumpAndSettle();

      final activeAfterTemplate = await di.sl<GetActiveProducts>()();
      expect(activeAfterTemplate.length, equals(2));

      // 5. Test Task 10.7 ("Tambah Lagi" / Add Again) on a Consumed product
      await tester.tap(find.text('Serum Niacinamide').first);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('mark_as_consumed_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tandai Habis').last);
      await tester.pumpAndSettle();

      // "Tambah Lagi" button MUST now be visible
      expect(find.byKey(const Key('add_again_button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('add_again_button')));
      await tester.pumpAndSettle();

      // AddProductScreen opens pre-filled from template with empty dates
      expect(find.byKey(const Key('template_prefill_banner')), findsOneWidget);
      expect(find.text('Serum Niacinamide'), findsOneWidget);
      expect(find.text('Belum dibuka (Status: Stored)'), findsOneWidget);

      // Go back & verify template deletion inside Template List Sheet
      await tester.tap(find.byTooltip('Tutup'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('products_templates_button')));
      await tester.pumpAndSettle();

      final savedList = await di.sl<GetTemplates>()();
      expect(savedList.length, equals(1));
      await tester.tap(
        find.byKey(Key('delete_template_${savedList.first.id}')),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('template_list_empty')), findsOneWidget);
      expect(find.text('Belum Ada Template'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 4));
      await tester.pump();
    },
  );
}
