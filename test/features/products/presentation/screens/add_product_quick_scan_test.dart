import 'dart:convert';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:useva/core/database/app_database.dart';
import 'package:useva/core/di/injection_container.dart' as di;
import 'package:useva/features/products/domain/services/barcode_lookup_service.dart';
import 'package:useva/features/products/presentation/screens/add_product_screen.dart';

void main() {
  late AppDatabase testDb;

  setUp(() async {
    await di.sl.reset();
    testDb = AppDatabase(NativeDatabase.memory());
    di.sl.registerLazySingleton<AppDatabase>(() => testDb);
    di.sl.registerLazySingleton<BarcodeLookupService>(
      () => BarcodeLookupService(
        httpGet: (uri) async {
          if (uri.host.contains('openfoodfacts')) {
            return jsonEncode({
              'status': 1,
              'product': {
                'product_name': 'Oatside Barista Blend',
                'brands': 'Oatside',
                'categories_tags': ['en:beverages'],
                'quantity': '1 L',
              },
            });
          }
          return null;
        },
      ),
    );
    await di.init();
  });

  tearDown(() async {
    await testDb.close();
    await di.sl.reset();
  });

  testWidgets(
      'Quick Scan Barcode and EXP OCR auto-fill AddProductScreen fields',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: AddProductScreen(
          onScanBarcode: (_) async => '8885012345678',
          onScanExpiryDate: (_) async => DateTime(2027, 8, 15),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Tap Scan Barcode -> verifies auto-fill of Name & Brand
    await tester.tap(find.byKey(const Key('add_product_scan_barcode_button')));
    await tester.pumpAndSettle();

    final nameField = tester.widget<TextFormField>(
      find.byKey(const Key('product_name_field')),
    );
    final brandField = tester.widget<TextFormField>(
      find.byKey(const Key('product_brand_field')),
    );
    expect(nameField.controller?.text, equals('Oatside Barista Blend'));
    expect(brandField.controller?.text, equals('Oatside'));
    expect(find.text('Product found from OpenFoodFacts.'), findsOneWidget);

    // 2. Tap Scan EXP -> verifies EXP date field updated
    await tester.tap(find.byKey(const Key('add_product_scan_exp_button')));
    await tester.pumpAndSettle();

    expect(find.text('15 Aug 2027'), findsOneWidget);
  });
}
