import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/features/categories/domain/entities/category.dart';
import 'package:useva/features/categories/domain/usecases/get_categories.dart';
import 'package:useva/features/products/domain/entities/product.dart';
import 'package:useva/features/products/domain/entities/product_event.dart';
import 'package:useva/features/products/domain/usecases/add_product_event.dart';
import 'package:useva/features/products/domain/usecases/get_product_by_id.dart';
import 'package:useva/features/products/domain/usecases/update_product.dart';
import 'package:useva/features/products/presentation/bloc/edit_product_cubit.dart';
import 'package:useva/features/products/presentation/bloc/edit_product_state.dart';

class MockGetProductById extends Mock implements GetProductById {}
class MockGetCategories extends Mock implements GetCategories {}
class MockUpdateProduct extends Mock implements UpdateProduct {}
class MockAddProductEvent extends Mock implements AddProductEvent {}

void main() {
  late MockGetProductById mockGetProductById;
  late MockGetCategories mockGetCategories;
  late MockUpdateProduct mockUpdateProduct;
  late EditProductCubit cubit;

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
    registerFallbackValue(
      ProductEvent(
        id: 'fallback_evt',
        productId: 'fallback_prod',
        eventType: EventType.updated,
        eventDate: DateTime(2026),
      ),
    );
  });

  setUp(() {
    mockGetProductById = MockGetProductById();
    mockGetCategories = MockGetCategories();
    mockUpdateProduct = MockUpdateProduct();

    cubit = EditProductCubit(
      getProductById: mockGetProductById,
      getCategories: mockGetCategories,
      updateProduct: mockUpdateProduct,
    );
  });

  tearDown(() {
    cubit.close();
  });

  final testProduct = Product(
    id: 'prod_1',
    name: 'Susu UHT',
    categoryId: 'cat_food_beverage',
    brand: 'Ultra Milk',
    lifecycleStatus: LifecycleStatus.stored,
    createdAt: DateTime(2026, 11, 1),
    updatedAt: DateTime(2026, 11, 1),
  );

  final testCategories = [
    Category(
      id: 'cat_food_beverage',
      name: 'Food & Beverage',
      createdAt: DateTime(2026, 11, 1),
    ),
  ];

  test('loadProduct emits [EditProductLoading, EditProductLoaded] on success', () async {
    when(() => mockGetProductById('prod_1')).thenAnswer((_) async => testProduct);
    when(() => mockGetCategories()).thenAnswer((_) async => testCategories);

    expectLater(
      cubit.stream,
      emitsInOrder([
        const EditProductLoading(),
        EditProductLoaded(product: testProduct, categories: testCategories),
      ]),
    );

    await cubit.loadProduct('prod_1');
  });

  test('loadProduct emits [EditProductLoading, EditProductFailure] when not found', () async {
    when(() => mockGetProductById('not_found')).thenAnswer((_) async => null);

    expectLater(
      cubit.stream,
      emitsInOrder([
        const EditProductLoading(),
        const EditProductFailure('Produk tidak ditemukan atau telah dihapus.'),
      ]),
    );

    await cubit.loadProduct('not_found');
  });

  test('submitUpdate emits [EditProductSubmitting, EditProductSuccess] on valid input', () async {
    when(() => mockGetProductById('prod_1')).thenAnswer((_) async => testProduct);
    when(() => mockGetCategories()).thenAnswer((_) async => testCategories);
    when(() => mockUpdateProduct(any())).thenAnswer((_) async {});

    await cubit.loadProduct('prod_1');

    expectLater(
      cubit.stream,
      emitsInOrder([
        EditProductSubmitting(product: testProduct, categories: testCategories),
        isA<EditProductSuccess>(),
      ]),
    );

    await cubit.submitUpdate(
      originalProduct: testProduct,
      name: 'Susu UHT Cokelat',
      categoryId: 'cat_food_beverage',
      brand: 'Ultra Milk',
    );

    verify(() => mockUpdateProduct(any())).called(1);
  });

  test('records EventType.updated event when product update succeeds',
      () async {
    final mockAddProductEvent = MockAddProductEvent();
    final customCubit = EditProductCubit(
      getProductById: mockGetProductById,
      getCategories: mockGetCategories,
      updateProduct: mockUpdateProduct,
      addProductEvent: mockAddProductEvent,
    );

    when(() => mockUpdateProduct(any())).thenAnswer((_) async {});
    when(() => mockAddProductEvent(any())).thenAnswer((_) async {});

    await customCubit.submitUpdate(
      originalProduct: testProduct,
      name: 'Susu UHT Vanilla',
      categoryId: 'cat_food_beverage',
    );

    expect(customCubit.state, isA<EditProductSuccess>());
    verify(() => mockUpdateProduct(any())).called(1);
    verify(() => mockAddProductEvent(any(
          that: isA<ProductEvent>().having(
            (e) => e.eventType,
            'eventType',
            EventType.updated,
          ),
        ))).called(1);

    await customCubit.close();
  });
}

