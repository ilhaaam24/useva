import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:useva/core/di/injection_container.dart';
import 'package:useva/core/services/image_service.dart';
import 'package:useva/features/categories/domain/entities/category.dart';
import 'package:useva/features/categories/domain/usecases/get_categories.dart';
import 'package:useva/features/products/domain/usecases/add_product.dart';
import 'package:useva/features/products/presentation/bloc/add_product_cubit.dart';
import 'package:useva/features/products/presentation/screens/add_product_screen.dart';

class MockGetCategories extends Mock implements GetCategories {}
class MockAddProduct extends Mock implements AddProduct {}

void main() {
  late MockGetCategories mockGetCategories;
  late MockAddProduct mockAddProduct;

  setUp(() {
    mockGetCategories = MockGetCategories();
    mockAddProduct = MockAddProduct();

    if (sl.isRegistered<GetCategories>()) {
      sl.unregister<GetCategories>();
    }
    sl.registerLazySingleton<GetCategories>(() => mockGetCategories);

    if (sl.isRegistered<AddProductCubit>()) {
      sl.unregister<AddProductCubit>();
    }
    sl.registerFactory(() => AddProductCubit(addProduct: mockAddProduct));

    if (!sl.isRegistered<ImageService>()) {
      sl.registerLazySingleton<ImageService>(() => ImageService());
    }
  });

  tearDown(() {
    if (sl.isRegistered<GetCategories>()) {
      sl.unregister<GetCategories>();
    }
    if (sl.isRegistered<AddProductCubit>()) {
      sl.unregister<AddProductCubit>();
    }
  });

  testWidgets('AddProductScreen renders form fields and validates empty name',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    when(() => mockGetCategories()).thenAnswer(
      (_) async => [
        Category(
          id: 'cat_1',
          name: 'Food & Beverage',
          createdAt: DateTime.now(),
        ),
      ],
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: AddProductScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify title and main fields
    expect(find.text('Tambah Produk'), findsOneWidget);
    expect(find.text('Foto Produk (Opsional)'), findsOneWidget);
    expect(find.text('Nama Produk *'), findsOneWidget);
    expect(find.text('Kategori *'), findsOneWidget);
    expect(find.text('Brand / Merek (Opsional)'), findsOneWidget);
    expect(find.text('Tanggal Pembelian'), findsOneWidget);
    expect(find.text('Tanggal Kedaluwarsa (EXP)'), findsOneWidget);
    expect(find.text('Tanggal Kemasan Dibuka'), findsOneWidget);
    expect(find.text('Durasi PAO'), findsOneWidget);
    expect(find.text('Simpan Produk'), findsOneWidget);

    // Tap submit button without filling name
    await tester.tap(find.text('Simpan Produk'));
    await tester.pumpAndSettle();

    // Verify validation error
    expect(find.text('Nama produk wajib diisi'), findsOneWidget);

    // Verify PAO info button opens explanation dialog
    expect(find.byKey(const Key('pao_info_button')), findsOneWidget);
    await tester.tap(find.byKey(const Key('pao_info_button')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('PAO (Period After Opening) adalah masa ketahanan produk'),
      findsOneWidget,
    );
    await tester.tap(find.text('Mengerti'));
    await tester.pumpAndSettle();
  });
}
