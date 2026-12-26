import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:useva/core/constants/enums.dart';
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
      'Sprint 13 Flow: open Calendar from Dashboard -> see distinct EXP & PAO markers -> tap date -> open Product Detail',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // Pick a day guaranteed to be inside the current month for PAO test (day 15 or today)
    final paoTargetDay = DateTime(now.year, now.month, today.day == 15 ? 16 : 15);
    final openedDateForPao = DateTime(
      paoTargetDay.year,
      paoTargetDay.month - 6,
      paoTargetDay.day,
    );

    final addCubit = di.sl<AddProductCubit>();
    await addCubit.submitProduct(
      name: 'Susu EXP Hari Ini',
      categoryId: 'cat_food_beverage',
      expiryDate: today,
    );
    expect(addCubit.state, isA<AddProductSuccess>());
    final expProduct = (addCubit.state as AddProductSuccess).product;

    await addCubit.submitProduct(
      name: 'Serum PAO Bulan Ini',
      categoryId: 'cat_skincare_beauty',
      openedDate: openedDateForPao,
      paoValue: 6,
      paoUnit: PaoUnit.month,
    );
    expect(addCubit.state, isA<AddProductSuccess>());
    final paoProduct = (addCubit.state as AddProductSuccess).product;
    await addCubit.close();

    await tester.pumpWidget(const UsevaApp());
    await tester.pumpAndSettle();

    // 1. Open Calendar from Dashboard AppBar
    await tester.tap(find.byKey(const Key('dashboard_calendar_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('calendar_screen')), findsOneWidget);
    expect(find.byKey(const Key('table_calendar_widget')), findsOneWidget);
    expect(find.text('EXP (1)'), findsOneWidget);
    expect(find.text('PAO (1)'), findsOneWidget);

    // 2. Verify distinct EXP & PAO markers exist on their respective days
    final expTag = '${today.year}-${today.month}-${today.day}';
    final paoTag =
        '${paoTargetDay.year}-${paoTargetDay.month}-${paoTargetDay.day}';
    expect(find.byKey(Key('calendar_marker_exp_$expTag')), findsOneWidget);
    expect(find.byKey(Key('calendar_marker_pao_$paoTag')), findsOneWidget);

    // 3. Today is selected by default -> Susu EXP Hari Ini appears below calendar
    expect(
      find.byKey(Key('calendar_event_tile_${expProduct.id}_expiry')),
      findsOneWidget,
    );
    expect(find.text('Susu EXP Hari Ini'), findsOneWidget);

    // 4. Tap PAO target day on calendar -> Serum PAO Bulan Ini appears below
    await tester.tap(find.text('${paoTargetDay.day}').first);
    await tester.pumpAndSettle();

    final paoTile = find.byKey(Key('calendar_event_tile_${paoProduct.id}_pao'));
    expect(paoTile, findsOneWidget);
    expect(find.text('Serum PAO Bulan Ini'), findsOneWidget);

    // 5. Tap the calendar item -> navigates to ProductDetailScreen
    await tester.tap(paoTile);
    await tester.pumpAndSettle();

    expect(find.text('Product Details'), findsOneWidget);
    expect(find.text('Serum PAO Bulan Ini'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 4));
    await tester.pump();
  });
}

