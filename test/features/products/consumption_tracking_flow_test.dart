import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:useva/core/database/app_database.dart';
import 'package:useva/core/di/injection_container.dart' as di;
import 'package:useva/features/products/presentation/bloc/add_product_cubit.dart';
import 'package:useva/features/products/presentation/bloc/add_product_state.dart';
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
    'Sprint 11 Flow: decrease quantity -> consumed with usage duration -> discarded with reason -> verified in History',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final now = DateTime.now();
      final opened45DaysAgo = DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(const Duration(days: 45));

      // Seed 2 products
      final addCubit = di.sl<AddProductCubit>();
      await addCubit.submitProduct(
        name: 'Masker Sheet Aloe',
        categoryId: 'cat_skincare_beauty',
        quantity: 5,
        unit: 'pcs',
        openedDate: opened45DaysAgo,
      );
      expect(addCubit.state, isA<AddProductSuccess>());
      final p1 = (addCubit.state as AddProductSuccess).product;

      await addCubit.submitProduct(
        name: 'Susu Segar',
        categoryId: 'cat_food_beverage',
        quantity: 1,
        unit: 'L',
      );
      expect(addCubit.state, isA<AddProductSuccess>());
      final p2 = (addCubit.state as AddProductSuccess).product;
      await addCubit.close();

      await tester.pumpWidget(const UsevaApp());
      await tester.pumpAndSettle();

      // 1. Go to My Products and open Masker Sheet Aloe
      await tester.tap(find.text('My Products'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Masker Sheet Aloe'));
      await tester.pumpAndSettle();

      // 2. Decrease quantity by 2 (5 -> 3 pcs)
      expect(find.byKey(const Key('decrease_quantity_button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('decrease_quantity_button')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('decrease_quantity_input')),
        '2',
      );
      await tester.tap(
        find.byKey(const Key('confirm_decrease_quantity_button')),
      );
      await tester.pumpAndSettle();

      // Verify quantity updated to 3 pcs & updated event logged in timeline
      expect(find.text('3 pcs'), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const Key('lifecycle_timeline_widget')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Quantity decreased by 2 pcs (3 pcs remaining)'), findsOneWidget);

      // 3. Mark Masker Sheet Aloe as Consumed -> verify usage duration shown
      await tester.ensureVisible(
        find.byKey(const Key('mark_as_consumed_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('mark_as_consumed_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mark as Consumed').last);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('detail_usage_duration')), findsOneWidget);
      expect(
        find.text('Usage duration: 1 month 15 days (since opened)'),
        findsOneWidget,
      );

      // 4. Go back to My Products, open Susu Segar, discard with reason "Kedaluwarsa"
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Susu Segar'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('mark_as_discarded_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('discard_reason_expired')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard Product').last);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('detail_discard_reason')), findsOneWidget);
      expect(find.text('Discard reason: Expired'), findsOneWidget);

      // 5. Go back & open History tab -> verify both duration and discard reason displayed
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(Key('history_usage_duration_${p1.id}')),
        findsOneWidget,
      );
      expect(
        find.text('Usage duration: 1 month 15 days (since opened)'),
        findsOneWidget,
      );
      expect(
        find.byKey(Key('history_discard_reason_${p2.id}')),
        findsOneWidget,
      );
      expect(find.text('Reason: Expired'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 4));
      await tester.pump();
    },
  );
}
