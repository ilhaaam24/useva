import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/core/database/app_database.dart';
import 'package:useva/core/di/injection_container.dart' as di;
import 'package:useva/core/theme/app_theme.dart';
import 'package:useva/features/products/domain/entities/product.dart';
import 'package:useva/features/products/domain/usecases/add_product.dart';
import 'package:useva/features/products/domain/usecases/get_product_by_id.dart';
import 'package:useva/features/products/presentation/screens/products_screen.dart';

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
    'Swipe right marks Stored product as In Use, swipe left marks as Consumed',
    (tester) async {
      final now = DateTime(2026, 11, 20);
      final seeded = Product(
        id: 'swipe_prod_1',
        name: 'Toner Mawar',
        categoryId: 'cat_skincare_beauty',
        expiryDate: DateTime(2027, 5, 20),
        paoValue: 6,
        paoUnit: PaoUnit.month,
        lifecycleStatus: LifecycleStatus.stored,
        createdAt: now,
        updatedAt: now,
      );
      await di.sl<AddProduct>()(seeded);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: ProductsScreen(now: now),
        ),
      );
      await tester.pumpAndSettle();

      final dismissibleFinder = find.byKey(
        const Key('product_swipe_swipe_prod_1'),
      );
      expect(dismissibleFinder, findsOneWidget);
      expect(find.text('Toner Mawar'), findsOneWidget);
      expect(find.text('Stored'), findsOneWidget);

      // 1. Swipe right -> Tandai Dibuka (Stored -> In Use, stays in list)
      await tester.drag(dismissibleFinder, const Offset(500, 0));
      await tester.pumpAndSettle();

      final opened = await di.sl<GetProductById>()('swipe_prod_1');
      expect(opened?.lifecycleStatus, LifecycleStatus.inUse);
      expect(opened?.openedDate, isNotNull);
      expect(find.text('Toner Mawar'), findsOneWidget);
      expect(find.text('In Use'), findsOneWidget);

      // Wait for snackbar to clear
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // 2. Swipe left -> Cancel keeps product in list
      await tester.drag(dismissibleFinder, const Offset(-500, 0));
      await tester.pumpAndSettle();

      expect(find.text('Mark Product as Consumed'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Toner Mawar'), findsOneWidget);
      final stillInUse = await di.sl<GetProductById>()('swipe_prod_1');
      expect(stillInUse?.lifecycleStatus, LifecycleStatus.inUse);

      // 3. Swipe left -> Confirm removes from active list and marks Consumed
      await tester.drag(dismissibleFinder, const Offset(-500, 0));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mark as Consumed').last);
      await tester.pumpAndSettle();

      expect(find.text('Toner Mawar'), findsNothing);
      final consumed = await di.sl<GetProductById>()('swipe_prod_1');
      expect(consumed?.lifecycleStatus, LifecycleStatus.consumed);

      // Clean up Drift stream timers
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 4));
      await tester.pump();
    },
  );
}
