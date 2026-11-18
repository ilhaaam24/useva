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

  final testCategory = Category(
    id: 'cat_skincare',
    name: 'Skincare',
    icon: 'spa',
    isDefault: true,
    createdAt: DateTime(2025, 1, 1),
  );

  testWidgets('renders photo banner when product has imagePath',
      (WidgetTester tester) async {
    final productWithPhoto = Product(
      id: 'prod_photo_1',
      name: 'Sunscreen Gel',
      categoryId: 'cat_skincare',
      imagePath: '/path/to/mock/photo.jpg',
      lifecycleStatus: LifecycleStatus.stored,
      createdAt: DateTime(2025, 1, 1),
      updatedAt: DateTime(2025, 1, 1),
    );

    when(() => mockGetProductById.watch('prod_photo_1'))
        .thenAnswer((_) => Stream.value(productWithPhoto));
    when(() => mockGetCategories())
        .thenAnswer((_) async => [testCategory]);

    await tester.pumpWidget(
      const MaterialApp(
        home: ProductDetailScreen(productId: 'prod_photo_1'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('product_detail_image')), findsOneWidget);
    expect(find.text('Sunscreen Gel'), findsOneWidget);
  });

  testWidgets('does not render photo banner when product imagePath is null',
      (WidgetTester tester) async {
    final productWithoutPhoto = Product(
      id: 'prod_photo_2',
      name: 'Facial Wash',
      categoryId: 'cat_skincare',
      imagePath: null,
      lifecycleStatus: LifecycleStatus.stored,
      createdAt: DateTime(2025, 1, 1),
      updatedAt: DateTime(2025, 1, 1),
    );

    when(() => mockGetProductById.watch('prod_photo_2'))
        .thenAnswer((_) => Stream.value(productWithoutPhoto));
    when(() => mockGetCategories())
        .thenAnswer((_) async => [testCategory]);

    await tester.pumpWidget(
      const MaterialApp(
        home: ProductDetailScreen(productId: 'prod_photo_2'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('product_detail_image')), findsNothing);
    expect(find.text('Facial Wash'), findsOneWidget);
  });
}

