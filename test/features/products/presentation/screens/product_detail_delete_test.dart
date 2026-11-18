import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/core/di/injection_container.dart';
import 'package:useva/features/categories/domain/entities/category.dart';
import 'package:useva/features/categories/domain/usecases/get_categories.dart';
import 'package:useva/features/products/domain/entities/product.dart';
import 'package:useva/features/products/domain/usecases/delete_product.dart';
import 'package:useva/features/products/domain/usecases/get_product_by_id.dart';
import 'package:useva/features/products/presentation/bloc/product_detail_cubit.dart';
import 'package:useva/features/products/presentation/screens/product_detail_screen.dart';

class MockGetProductById extends Mock implements GetProductById {}
class MockGetCategories extends Mock implements GetCategories {}
class MockDeleteProduct extends Mock implements DeleteProduct {}

void main() {
  late MockGetProductById mockGetProductById;
  late MockGetCategories mockGetCategories;
  late MockDeleteProduct mockDeleteProduct;

  setUp(() {
    mockGetProductById = MockGetProductById();
    mockGetCategories = MockGetCategories();
    mockDeleteProduct = MockDeleteProduct();

    if (sl.isRegistered<ProductDetailCubit>()) {
      sl.unregister<ProductDetailCubit>();
    }
    sl.registerFactory(
      () => ProductDetailCubit(
        getProductById: mockGetProductById,
        getCategories: mockGetCategories,
        deleteProduct: mockDeleteProduct,
      ),
    );
  });

  tearDown(() {
    if (sl.isRegistered<ProductDetailCubit>()) {
      sl.unregister<ProductDetailCubit>();
    }
  });

  final testProduct = Product(
    id: 'prod_del_1',
    name: 'Susu UHT',
    categoryId: 'cat_food',
    lifecycleStatus: LifecycleStatus.stored,
    createdAt: DateTime(2026, 11, 1),
    updatedAt: DateTime(2026, 11, 1),
  );

  testWidgets('Tapping Hapus Produk shows confirmation dialog',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    when(() => mockGetCategories()).thenAnswer((_) async => <Category>[]);
    when(() => mockGetProductById.watch('prod_del_1'))
        .thenAnswer((_) => Stream.value(testProduct));
    when(() => mockDeleteProduct('prod_del_1')).thenAnswer((_) async {});

    await tester.pumpWidget(
      const MaterialApp(
        home: ProductDetailScreen(productId: 'prod_del_1'),
      ),
    );
    await tester.pumpAndSettle();

    // Verify detail screen content
    expect(find.text('Detail Produk'), findsOneWidget);
    expect(find.text('Susu UHT'), findsOneWidget);

    // Tap Hapus Produk button
    final deleteButton = find.widgetWithText(OutlinedButton, 'Hapus Produk');
    expect(deleteButton, findsOneWidget);
    await tester.tap(deleteButton);
    await tester.pumpAndSettle();

    // Verify confirmation dialog
    expect(find.text('Apakah Anda yakin ingin menghapus produk "Susu UHT"? Data yang dihapus tidak dapat dikembalikan.'), findsOneWidget);
    expect(find.text('Batal'), findsOneWidget);
    expect(find.text('Hapus'), findsOneWidget);

    // Tap Batal first
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    verifyNever(() => mockDeleteProduct('prod_del_1'));

    // Tap Hapus Produk button again and confirm
    await tester.tap(deleteButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    verify(() => mockDeleteProduct('prod_del_1')).called(1);
  });
}

