import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/features/products/data/datasources/product_local_data_source.dart';
import 'package:useva/features/products/data/models/product_model.dart';
import 'package:useva/features/products/data/repositories/product_repository_impl.dart';
import 'package:useva/features/products/domain/entities/product.dart';

class MockProductLocalDataSource extends Mock
    implements ProductLocalDataSource {}

void main() {
  late MockProductLocalDataSource mockDataSource;
  late ProductRepositoryImpl repository;

  setUp(() {
    mockDataSource = MockProductLocalDataSource();
    repository = ProductRepositoryImpl(mockDataSource);
    registerFallbackValue(
      ProductModel(
        id: 'fallback',
        name: 'fallback',
        categoryId: 'cat_other',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );
  });

  final now = DateTime(2026, 11, 18);
  final testProduct = Product(
    id: 'prod_1',
    name: 'Coffee Beans',
    categoryId: 'cat_food_beverage',
    lifecycleStatus: LifecycleStatus.stored,
    createdAt: now,
    updatedAt: now,
  );

  final testProductModel = ProductModel.fromEntity(testProduct);

  test('getProducts delegates to localDataSource.getAllProducts', () async {
    when(() => mockDataSource.getAllProducts())
        .thenAnswer((_) async => [testProductModel]);

    final result = await repository.getProducts();

    expect(result, equals([testProductModel]));
    verify(() => mockDataSource.getAllProducts()).called(1);
  });

  test('getActiveProducts delegates to localDataSource.getActiveProducts',
      () async {
    when(() => mockDataSource.getActiveProducts())
        .thenAnswer((_) async => [testProductModel]);

    final result = await repository.getActiveProducts();

    expect(result, equals([testProductModel]));
    verify(() => mockDataSource.getActiveProducts()).called(1);
  });

  test('getProductById delegates to localDataSource.getProductById', () async {
    when(() => mockDataSource.getProductById('prod_1'))
        .thenAnswer((_) async => testProductModel);

    final result = await repository.getProductById('prod_1');

    expect(result, equals(testProductModel));
    verify(() => mockDataSource.getProductById('prod_1')).called(1);
  });

  test('addProduct converts entity to model and inserts', () async {
    when(() => mockDataSource.insertProduct(any()))
        .thenAnswer((_) async {});

    await repository.addProduct(testProduct);

    verify(() => mockDataSource.insertProduct(any())).called(1);
  });

  test('updateProduct converts entity to model and updates', () async {
    when(() => mockDataSource.updateProduct(any()))
        .thenAnswer((_) async {});

    await repository.updateProduct(testProduct);

    verify(() => mockDataSource.updateProduct(any())).called(1);
  });

  test('deleteProduct delegates to localDataSource.deleteProduct', () async {
    when(() => mockDataSource.deleteProduct('prod_1'))
        .thenAnswer((_) async {});

    await repository.deleteProduct('prod_1');

    verify(() => mockDataSource.deleteProduct('prod_1')).called(1);
  });
}

