import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/features/products/domain/entities/product.dart';
import 'package:useva/features/products/domain/entities/product_event.dart';
import 'package:useva/features/products/domain/usecases/add_product.dart';
import 'package:useva/features/products/domain/usecases/add_product_event.dart';
import 'package:useva/features/products/presentation/bloc/add_product_cubit.dart';
import 'package:useva/features/products/presentation/bloc/add_product_state.dart';

class MockAddProduct extends Mock implements AddProduct {}
class MockAddProductEvent extends Mock implements AddProductEvent {}

void main() {
  late MockAddProduct mockAddProduct;
  late AddProductCubit cubit;

  setUp(() {
    mockAddProduct = MockAddProduct();
    cubit = AddProductCubit(addProduct: mockAddProduct);
    registerFallbackValue(
      Product(
        id: 'fallback',
        name: 'fallback',
        categoryId: 'cat_food_beverage',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );
    registerFallbackValue(
      ProductEvent(
        id: 'fallback_evt',
        productId: 'fallback_prod',
        eventType: EventType.created,
        eventDate: DateTime.now(),
      ),
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  test('initial state is AddProductInitial', () {
    expect(cubit.state, equals(const AddProductInitial()));
  });

  test('emits AddProductFailure when name is empty', () async {
    await cubit.submitProduct(
      name: '',
      categoryId: 'cat_food_beverage',
    );

    expect(cubit.state, isA<AddProductFailure>());
    expect((cubit.state as AddProductFailure).message,
        contains('Nama produk tidak boleh kosong'));
  });

  test('emits AddProductFailure when category is empty', () async {
    await cubit.submitProduct(
      name: 'Milk',
      categoryId: '   ',
    );

    expect(cubit.state, isA<AddProductFailure>());
    expect((cubit.state as AddProductFailure).message,
        contains('Kategori produk harus dipilih'));
  });

  test('emits AddProductFailure when expiryDate is before purchaseDate',
      () async {
    final purchase = DateTime(2026, 11, 10);
    final expiry = DateTime(2026, 11, 5);

    await cubit.submitProduct(
      name: 'Milk',
      categoryId: 'cat_food_beverage',
      purchaseDate: purchase,
      expiryDate: expiry,
    );

    expect(cubit.state, isA<AddProductFailure>());
    expect((cubit.state as AddProductFailure).message,
        contains('Tanggal EXP tidak boleh sebelum tanggal pembelian'));
  });

  test('emits AddProductFailure when openedDate is before purchaseDate',
      () async {
    final purchase = DateTime(2026, 11, 10);
    final opened = DateTime(2026, 11, 5);

    await cubit.submitProduct(
      name: 'Milk',
      categoryId: 'cat_food_beverage',
      purchaseDate: purchase,
      openedDate: opened,
    );

    expect(cubit.state, isA<AddProductFailure>());
    expect((cubit.state as AddProductFailure).message,
        contains('Tanggal dibuka tidak boleh sebelum tanggal pembelian'));
  });

  test('emits AddProductFailure when paoValue <= 0', () async {
    await cubit.submitProduct(
      name: 'Cream',
      categoryId: 'cat_skincare_beauty',
      paoValue: 0,
    );

    expect(cubit.state, isA<AddProductFailure>());
    expect((cubit.state as AddProductFailure).message,
        contains('Durasi PAO harus lebih dari 0'));
  });

  test('emits [AddProductLoading, AddProductSuccess] on valid submission',
      () async {
    when(() => mockAddProduct(any())).thenAnswer((_) async {});

    final expectation = expectLater(
      cubit.stream,
      emitsInOrder([
        const AddProductLoading(),
        isA<AddProductSuccess>().having(
          (s) => s.product.name,
          'name',
          'Sunscreen',
        ).having(
          (s) => s.product.lifecycleStatus,
          'lifecycleStatus',
          LifecycleStatus.stored,
        ),
      ]),
    );

    await cubit.submitProduct(
      name: 'Sunscreen',
      categoryId: 'cat_skincare_beauty',
      paoValue: 6,
      paoUnit: PaoUnit.month,
    );

    await expectation;
  });

  test('sets lifecycleStatus to inUse when openedDate is provided', () async {
    when(() => mockAddProduct(any())).thenAnswer((_) async {});

    final expectation = expectLater(
      cubit.stream,
      emitsInOrder([
        const AddProductLoading(),
        isA<AddProductSuccess>().having(
          (s) => s.product.lifecycleStatus,
          'lifecycleStatus',
          LifecycleStatus.inUse,
        ),
      ]),
    );

    await cubit.submitProduct(
      name: 'Shampoo',
      categoryId: 'cat_personal_care',
      openedDate: DateTime(2026, 11, 15),
    );

    await expectation;
  });

  test('emits [AddProductLoading, AddProductFailure] on repository error',
      () async {
    when(() => mockAddProduct(any()))
        .thenThrow(Exception('database write failed'));

    final expectation = expectLater(
      cubit.stream,
      emitsInOrder([
        const AddProductLoading(),
        isA<AddProductFailure>().having(
          (s) => s.message,
          'message',
          contains('database write failed'),
        ),
      ]),
    );

    await cubit.submitProduct(
      name: 'Sunscreen',
      categoryId: 'cat_skincare_beauty',
    );

    await expectation;
  });

  test('records EventType.created event when product is saved successfully',
      () async {
    final mockAddProductEvent = MockAddProductEvent();
    final customCubit = AddProductCubit(
      addProduct: mockAddProduct,
      addProductEvent: mockAddProductEvent,
    );

    when(() => mockAddProduct(any())).thenAnswer((_) async {});
    when(() => mockAddProductEvent(any())).thenAnswer((_) async {});

    await customCubit.submitProduct(
      name: 'Moisturizer',
      categoryId: 'cat_skincare_beauty',
    );

    expect(customCubit.state, isA<AddProductSuccess>());
    verify(() => mockAddProduct(any())).called(1);
    verify(() => mockAddProductEvent(any(
          that: isA<ProductEvent>().having(
            (e) => e.eventType,
            'eventType',
            EventType.created,
          ),
        ))).called(1);

    await customCubit.close();
  });
}

