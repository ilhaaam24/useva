import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/features/products/domain/entities/product.dart';
import 'package:useva/features/products/domain/repositories/product_repository.dart';
import 'package:useva/features/products/domain/usecases/add_product.dart';
import 'package:useva/features/products/domain/usecases/delete_product.dart';
import 'package:useva/features/products/domain/usecases/get_active_products.dart';
import 'package:useva/features/products/domain/usecases/get_all_products.dart';
import 'package:useva/features/products/domain/usecases/get_product_by_id.dart';
import 'package:useva/features/products/domain/usecases/update_product.dart';

class MockProductRepository extends Mock implements ProductRepository {}

void main() {
  late MockProductRepository mockRepository;
  late AddProduct addProduct;
  late UpdateProduct updateProduct;
  late DeleteProduct deleteProduct;
  late GetAllProducts getAllProducts;
  late GetActiveProducts getActiveProducts;
  late GetProductById getProductById;

  setUp(() {
    mockRepository = MockProductRepository();
    addProduct = AddProduct(mockRepository);
    updateProduct = UpdateProduct(mockRepository);
    deleteProduct = DeleteProduct(mockRepository);
    getAllProducts = GetAllProducts(mockRepository);
    getActiveProducts = GetActiveProducts(mockRepository);
    getProductById = GetProductById(mockRepository);
  });

  final now = DateTime(2026, 11, 18);
  final testProduct = Product(
    id: 'prod_1',
    name: 'Face Cleanser',
    categoryId: 'cat_skincare_beauty',
    lifecycleStatus: LifecycleStatus.stored,
    createdAt: now,
    updatedAt: now,
  );

  test('AddProduct executes repository.addProduct', () async {
    when(() => mockRepository.addProduct(testProduct))
        .thenAnswer((_) async {});

    await addProduct(testProduct);

    verify(() => mockRepository.addProduct(testProduct)).called(1);
  });

  test('GetAllProducts executes repository.getProducts', () async {
    when(() => mockRepository.getProducts())
        .thenAnswer((_) async => [testProduct]);

    final result = await getAllProducts();

    expect(result, equals([testProduct]));
    verify(() => mockRepository.getProducts()).called(1);
  });

  test('GetActiveProducts executes repository.getActiveProducts', () async {
    when(() => mockRepository.getActiveProducts())
        .thenAnswer((_) async => [testProduct]);

    final result = await getActiveProducts();

    expect(result, equals([testProduct]));
    verify(() => mockRepository.getActiveProducts()).called(1);
  });

  test('GetProductById executes repository.getProductById', () async {
    when(() => mockRepository.getProductById('prod_1'))
        .thenAnswer((_) async => testProduct);

    final result = await getProductById('prod_1');

    expect(result, equals(testProduct));
    verify(() => mockRepository.getProductById('prod_1')).called(1);
  });

  test('UpdateProduct executes repository.updateProduct', () async {
    final updatedProduct = testProduct.copyWith(name: 'Updated Name');
    when(() => mockRepository.updateProduct(updatedProduct))
        .thenAnswer((_) async {});

    await updateProduct(updatedProduct);

    verify(() => mockRepository.updateProduct(updatedProduct)).called(1);
  });

  test('DeleteProduct executes repository.deleteProduct', () async {
    when(() => mockRepository.deleteProduct('prod_1'))
        .thenAnswer((_) async {});

    await deleteProduct('prod_1');

    verify(() => mockRepository.deleteProduct('prod_1')).called(1);
  });
}

