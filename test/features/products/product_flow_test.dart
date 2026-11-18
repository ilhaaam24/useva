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

  testWidgets('Flow: My Products -> Add Product -> List Item -> View Detail',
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

    // 2. Verify empty state
    expect(find.text('Belum Ada Produk'), findsOneWidget);

    // 3. Tap "Tambah Produk Pertama"
    final addFirstButton = find.text('Tambah Produk Pertama');
    expect(addFirstButton, findsOneWidget);
    await tester.tap(addFirstButton);
    await tester.pumpAndSettle();

    // 4. Fill Add Product form
    expect(find.text('Tambah Produk'), findsOneWidget);

    final nameField = find.widgetWithText(TextFormField, 'Nama Produk *');
    await tester.enterText(nameField, 'Hydrating Cleanser');

    final brandField = find.widgetWithText(TextFormField, 'Brand / Merek (Opsional)');
    await tester.enterText(brandField, 'CeraVe');

    final paoField = find.widgetWithText(TextFormField, 'Durasi PAO');
    await tester.enterText(paoField, '12');

    // 5. Submit Form
    final saveButton = find.text('Simpan Produk');
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    // 6. Verify back to My Products and newly added product is visible
    expect(find.text('Hydrating Cleanser'), findsOneWidget);
    expect(find.text('CeraVe'), findsOneWidget);
    expect(find.text('PAO: 12M'), findsOneWidget);

    // 7. Tap on the product card to open Product Detail
    await tester.tap(find.text('Hydrating Cleanser'));
    await tester.pumpAndSettle();

    // 8. Verify Product Detail content
    expect(find.text('Detail Produk'), findsOneWidget);
    expect(find.text('Hydrating Cleanser'), findsOneWidget);
    expect(find.text('CeraVe'), findsOneWidget);
    expect(find.text('Period After Opening (PAO)'), findsOneWidget);
    expect(find.text('12 Bulan (M)'), findsOneWidget);
    expect(find.text('Tanggal Kedaluwarsa (EXP)'), findsOneWidget);
    expect(find.text('Tidak dicatat'), findsOneWidget);

    // Cleanly unmount widgets and pump zero duration to flush Drift's stream cleanup timer
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 4));
    await tester.pump();
  });
}
