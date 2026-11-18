import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/features/categories/domain/entities/category.dart';
import 'package:useva/features/categories/domain/usecases/get_categories.dart';
import 'package:useva/features/products/domain/entities/product.dart';
import 'package:useva/features/products/domain/usecases/delete_product.dart';
import 'package:useva/features/products/domain/usecases/get_product_by_id.dart';
import 'package:useva/features/products/presentation/bloc/product_detail_cubit.dart';
import 'package:useva/features/products/presentation/bloc/product_detail_state.dart';

class MockGetProductById extends Mock implements GetProductById {}
class MockGetCategories extends Mock implements GetCategories {}
class MockDeleteProduct extends Mock implements DeleteProduct {}

void main() {
  late MockGetProductById mockGetProductById;
  late MockGetCategories mockGetCategories;
  late MockDeleteProduct mockDeleteProduct;
  late ProductDetailCubit cubit;

  setUp(() {
    mockGetProductById = MockGetProductById();
    mockGetCategories = MockGetCategories();
    mockDeleteProduct = MockDeleteProduct();

    cubit = ProductDetailCubit(
      getProductById: mockGetProductById,
      getCategories: mockGetCategories,
      deleteProduct: mockDeleteProduct,
    );
  });

  tearDown(() {
    cubit.close();
  });

  final testProduct = Product(
    id: 'prod_1',
    name: 'Susu UHT',
    categoryId: 'cat_food',
    lifecycleStatus: LifecycleStatus.stored,
    createdAt: DateTime(2026, 11, 1),
    updatedAt: DateTime(2026, 11, 1),
  );

  final testCategories = [
    Category(
      id: 'cat_food',
      name: 'Food & Beverage',
      createdAt: DateTime(2026, 11, 1),
    ),
  ];

  test('loadProduct streams ProductDetailLoaded', () async {
    when(() => mockGetCategories()).thenAnswer((_) async => testCategories);
    when(() => mockGetProductById.watch('prod_1'))
        .thenAnswer((_) => Stream.value(testProduct));

    expectLater(
      cubit.stream,
      emitsInOrder([
        const ProductDetailLoading(),
        ProductDetailLoaded(product: testProduct, category: testCategories.first),
      ]),
    );

    cubit.loadProduct('prod_1');
  });

  test('deleteCurrentProduct calls deleteProduct and emits ProductDetailDeleted', () async {
    when(() => mockGetCategories()).thenAnswer((_) async => testCategories);
    when(() => mockGetProductById.watch('prod_1'))
        .thenAnswer((_) => Stream.value(testProduct));
    when(() => mockDeleteProduct('prod_1')).thenAnswer((_) async {});

    cubit.loadProduct('prod_1');
    await Future.delayed(Duration.zero);

    expectLater(
      cubit.stream,
      emitsInOrder([
        const ProductDetailDeleted('Susu UHT'),
      ]),
    );

    await cubit.deleteCurrentProduct('prod_1');
    verify(() => mockDeleteProduct('prod_1')).called(1);
  });
}
