import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/features/products/domain/entities/product.dart';
import 'package:useva/features/products/domain/usecases/get_active_products.dart';
import 'package:useva/features/products/presentation/bloc/product_list_cubit.dart';
import 'package:useva/features/products/presentation/bloc/product_list_state.dart';

class MockGetActiveProducts extends Mock implements GetActiveProducts {}

void main() {
  late MockGetActiveProducts mockGetActiveProducts;
  late ProductListCubit cubit;
  late StreamController<List<Product>> controller;

  setUp(() {
    mockGetActiveProducts = MockGetActiveProducts();
    controller = StreamController<List<Product>>.broadcast();
    when(() => mockGetActiveProducts.watch())
        .thenAnswer((_) => controller.stream);
    cubit = ProductListCubit(getActiveProducts: mockGetActiveProducts);
  });

  tearDown(() async {
    await cubit.close();
    await controller.close();
  });

  final now = DateTime(2026, 11, 18);
  final testProduct = Product(
    id: 'prod_1',
    name: 'Toner',
    categoryId: 'cat_skincare_beauty',
    lifecycleStatus: LifecycleStatus.stored,
    createdAt: now,
    updatedAt: now,
  );

  test('initial state is ProductListInitial', () {
    expect(cubit.state, equals(const ProductListInitial()));
  });

  test('emits [ProductListLoading, ProductListEmpty] when empty list is emitted',
      () async {
    final expected = [
      const ProductListLoading(),
      const ProductListEmpty(),
    ];

    final expectation = expectLater(cubit.stream, emitsInOrder(expected));

    cubit.loadActiveProducts();
    controller.add([]);

    await expectation;
  });

  test('emits [ProductListLoading, ProductListLoaded] when products are emitted',
      () async {
    final expected = [
      const ProductListLoading(),
      ProductListLoaded([testProduct]),
    ];

    final expectation = expectLater(cubit.stream, emitsInOrder(expected));

    cubit.loadActiveProducts();
    controller.add([testProduct]);

    await expectation;
  });

  test('emits [ProductListLoading, ProductListError] on stream error', () async {
    final expected = [
      const ProductListLoading(),
      const ProductListError('Exception: database failure'),
    ];

    final expectation = expectLater(cubit.stream, emitsInOrder(expected));

    cubit.loadActiveProducts();
    controller.addError(Exception('database failure'));

    await expectation;
  });
}
