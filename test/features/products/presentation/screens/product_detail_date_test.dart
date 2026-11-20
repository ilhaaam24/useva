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
    id: 'cat_skincare_beauty',
    name: 'Skincare & Beauty',
    icon: 'spa',
    isDefault: true,
    createdAt: DateTime(2025, 1, 1),
  );

  testWidgets(
      'displays calculated PAO end date and status banner when openedDate + PAO exist',
      (WidgetTester tester) async {
    final product = Product(
      id: 'prod_pao_1',
      name: 'Niacinamide Serum',
      categoryId: 'cat_skincare_beauty',
      expiryDate: DateTime(2027, 12, 31),
      openedDate: DateTime(2026, 5, 20),
      paoValue: 6,
      paoUnit: PaoUnit.month, // ends 20 November 2026
      lifecycleStatus: LifecycleStatus.inUse,
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );

    when(() => mockGetProductById.watch('prod_pao_1'))
        .thenAnswer((_) => Stream.value(product));
    when(() => mockGetCategories())
        .thenAnswer((_) async => [testCategory]);

    await tester.pumpWidget(
      MaterialApp(
        home: ProductDetailScreen(
          productId: 'prod_pao_1',
          now: DateTime(2026, 11, 20),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('product_detail_status_banner')), findsOneWidget);
    expect(find.text('PAO berakhir hari ini'), findsOneWidget);
    final paoEndFinder = find.byKey(const Key('product_detail_pao_end_date'));
    expect(paoEndFinder, findsOneWidget);
    expect(
      find.descendant(
        of: paoEndFinder,
        matching: find.textContaining('20 November 2026'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('hides calculated PAO end date when openedDate is null',
      (WidgetTester tester) async {
    final product = Product(
      id: 'prod_pao_2',
      name: 'Unopened Cleanser',
      categoryId: 'cat_skincare_beauty',
      paoValue: 12,
      paoUnit: PaoUnit.month,
      lifecycleStatus: LifecycleStatus.stored,
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );

    when(() => mockGetProductById.watch('prod_pao_2'))
        .thenAnswer((_) => Stream.value(product));
    when(() => mockGetCategories())
        .thenAnswer((_) async => [testCategory]);

    await tester.pumpWidget(
      MaterialApp(
        home: ProductDetailScreen(
          productId: 'prod_pao_2',
          now: DateTime(2026, 11, 20),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('product_detail_pao_end_date')), findsNothing);
    expect(find.byKey(const Key('product_detail_status_banner')), findsNothing);
    expect(find.text('12 Bulan (M)'), findsOneWidget);
  });
}
