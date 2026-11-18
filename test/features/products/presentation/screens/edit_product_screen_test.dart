import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/core/di/injection_container.dart';
import 'package:useva/core/services/image_service.dart';
import 'package:useva/features/categories/domain/entities/category.dart';
import 'package:useva/features/categories/domain/usecases/get_categories.dart';
import 'package:useva/features/products/domain/entities/product.dart';
import 'package:useva/features/products/domain/usecases/get_product_by_id.dart';
import 'package:useva/features/products/domain/usecases/update_product.dart';
import 'package:useva/features/products/presentation/bloc/edit_product_cubit.dart';
import 'package:useva/features/products/presentation/screens/edit_product_screen.dart';

class MockGetProductById extends Mock implements GetProductById {}
class MockGetCategories extends Mock implements GetCategories {}
class MockUpdateProduct extends Mock implements UpdateProduct {}

void main() {
  late MockGetProductById mockGetProductById;
  late MockGetCategories mockGetCategories;
  late MockUpdateProduct mockUpdateProduct;

  setUpAll(() {
    registerFallbackValue(
      Product(
        id: 'fallback',
        name: 'fallback',
        categoryId: 'fallback',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
    );
  });

  setUp(() {
    mockGetProductById = MockGetProductById();
    mockGetCategories = MockGetCategories();
    mockUpdateProduct = MockUpdateProduct();

    if (sl.isRegistered<EditProductCubit>()) {
      sl.unregister<EditProductCubit>();
    }
    sl.registerFactory(
      () => EditProductCubit(
        getProductById: mockGetProductById,
        getCategories: mockGetCategories,
        updateProduct: mockUpdateProduct,
      ),
    );

    if (!sl.isRegistered<ImageService>()) {
      sl.registerLazySingleton<ImageService>(() => ImageService());
    }
  });

  tearDown(() {
    if (sl.isRegistered<EditProductCubit>()) {
      sl.unregister<EditProductCubit>();
    }
  });

  final testProduct = Product(
    id: 'prod_edit_1',
    name: 'Moisturizing Cream',
    categoryId: 'cat_skincare',
    brand: 'CeraVe',
    lifecycleStatus: LifecycleStatus.stored,
    createdAt: DateTime(2026, 11, 1),
    updatedAt: DateTime(2026, 11, 1),
  );

  final testCategories = [
    Category(
      id: 'cat_skincare',
      name: 'Skincare',
      createdAt: DateTime(2026, 11, 1),
    ),
  ];

  testWidgets('EditProductScreen renders prefilled data and submits update',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    when(() => mockGetProductById('prod_edit_1'))
        .thenAnswer((_) async => testProduct);
    when(() => mockGetCategories()).thenAnswer((_) async => testCategories);
    when(() => mockUpdateProduct(any())).thenAnswer((_) async {});

    final router = GoRouter(
      initialLocation: '/products/prod_edit_1/edit',
      routes: [
        GoRoute(
          path: '/products/:id/edit',
          builder: (context, state) {
            final id = state.pathParameters['id'] ?? '';
            return EditProductScreen(productId: id);
          },
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();

    // Verify Title and prefilled content
    expect(find.text('Edit Produk'), findsOneWidget);
    expect(find.text('Foto Produk (Opsional)'), findsOneWidget);
    expect(find.text('Moisturizing Cream'), findsOneWidget);
    expect(find.text('CeraVe'), findsOneWidget);
    expect(find.text('Simpan Perubahan'), findsOneWidget);

    // Edit the name
    final nameField = find.byKey(const Key('edit_product_name_field'));
    await tester.enterText(nameField, 'Moisturizing Cream Updated');

    // Tap submit button
    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();

    verify(() => mockUpdateProduct(any())).called(1);
  });
}
