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
    'Sprint 6 Lifecycle Flow: stored -> opened -> consumed & stored -> discarded',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const UsevaApp());
      await tester.pumpAndSettle();

      // =========================================================================
      // Flow 1: stored -> opened -> consumed
      // =========================================================================
      // 1. Add first product from Dashboard empty state
      await tester.tap(find.byKey(const Key('dashboard_empty_add_button')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('product_name_field')),
        'Toner Hydrating',
      );
      await tester.enterText(find.byKey(const Key('product_pao_field')), '6');
      await tester.tap(find.text('Save Product'));
      await tester.pumpAndSettle();

      // 2. Verify product appears on Dashboard and tap to open Product Detail
      expect(find.text('Toner Hydrating'), findsWidgets);
      await tester.tap(find.text('Toner Hydrating').first);
      await tester.pumpAndSettle();

      // 3. Verify all 3 lifecycle actions are visible for Stored product
      expect(find.byKey(const Key('mark_as_opened_button')), findsOneWidget);
      expect(find.byKey(const Key('mark_as_consumed_button')), findsOneWidget);
      expect(find.byKey(const Key('mark_as_discarded_button')), findsOneWidget);

      // 4. Mark as Opened
      await tester.tap(find.byKey(const Key('mark_as_opened_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_mark_opened_button')));
      await tester.pumpAndSettle();

      // Verify transitioned to In Use, PAO end date calculated, Mark as Opened hidden
      expect(find.byKey(const Key('mark_as_opened_button')), findsNothing);
      expect(
        find.byKey(const Key('product_detail_pao_end_date')),
        findsOneWidget,
      );
      expect(find.text('Status: In Use'), findsOneWidget);

      // 5. Mark as Consumed with confirmation dialog
      await tester.tap(find.byKey(const Key('mark_as_consumed_button')));
      await tester.pumpAndSettle();
      expect(find.text('Mark Product as Consumed'), findsOneWidget);
      // Tap dialog confirm button ('Mark as Consumed')
      await tester.tap(find.text('Mark as Consumed').last);
      await tester.pumpAndSettle();

      // Verify completed banner & timeline shows Created -> Opened -> Consumed
      expect(
        find.byKey(const Key('lifecycle_completed_banner')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('lifecycle_actions_section')), findsNothing);

      await tester.ensureVisible(
        find.byKey(const Key('lifecycle_timeline_widget')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('lifecycle_timeline_widget')),
        findsOneWidget,
      );
      expect(find.text('Created'), findsOneWidget);
      expect(find.text('Opened'), findsOneWidget);
      expect(find.text('Consumed'), findsOneWidget);

      // 6. Go back to Dashboard -> product must NOT appear in active Dashboard
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dashboard_empty_state')), findsOneWidget);

      // 7. Switch to History tab -> product MUST appear as Consumed
      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(find.text('Toner Hydrating'), findsOneWidget);
      expect(find.text('Consumed'), findsOneWidget);

      // =========================================================================
      // Flow 2: stored -> discarded
      // =========================================================================
      await tester.tap(find.text('My Products'));
      await tester.pumpAndSettle();
      expect(find.text('No Products Yet'), findsOneWidget);

      await tester.tap(find.text('Add Product'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('product_name_field')),
        'Susu Kedaluwarsa',
      );
      await tester.tap(find.text('Save Product'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Susu Kedaluwarsa'));
      await tester.pumpAndSettle();

      // Tap Buang Produk directly from Stored
      await tester.tap(find.byKey(const Key('mark_as_discarded_button')));
      await tester.pumpAndSettle();
      expect(find.text('Discard Product'), findsWidgets);
      await tester.tap(find.text('Discard Product').last);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('lifecycle_completed_banner')),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Must not appear in active My Products list
      expect(find.text('Susu Kedaluwarsa'), findsNothing);

      // Switch to History -> both Consumed and Discarded appear
      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(find.text('Toner Hydrating'), findsOneWidget);
      expect(find.text('Susu Kedaluwarsa'), findsOneWidget);
      expect(find.text('Discarded'), findsOneWidget);

      // Cleanly unmount widgets and flush Drift's stream cleanup timer
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 4));
      await tester.pump();
    },
  );
}
