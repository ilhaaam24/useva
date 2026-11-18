import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:useva/features/categories/data/datasources/category_local_data_source.dart';
import 'package:useva/features/categories/data/models/category_model.dart';
import 'package:useva/features/categories/data/repositories/category_repository_impl.dart';
import 'package:useva/features/categories/domain/entities/category.dart';
import 'package:useva/features/categories/domain/repositories/category_repository.dart';
import 'package:useva/features/categories/domain/usecases/get_categories.dart';

class MockCategoryLocalDataSource extends Mock
    implements CategoryLocalDataSource {}

class MockCategoryRepository extends Mock implements CategoryRepository {}

void main() {
  final now = DateTime(2026, 11, 18);
  final testCategory = Category(
    id: 'cat_skincare_beauty',
    name: 'Skincare & Beauty',
    icon: 'spa',
    isDefault: true,
    createdAt: now,
  );
  final testCategoryModel = CategoryModel.fromEntity(testCategory);

  group('CategoryRepositoryImpl', () {
    late MockCategoryLocalDataSource mockDataSource;
    late CategoryRepositoryImpl repository;

    setUp(() {
      mockDataSource = MockCategoryLocalDataSource();
      repository = CategoryRepositoryImpl(mockDataSource);
    });

    test('getCategories delegates to localDataSource.getAllCategories', () async {
      when(() => mockDataSource.getAllCategories())
          .thenAnswer((_) async => [testCategoryModel]);

      final result = await repository.getCategories();
      expect(result, equals([testCategoryModel]));
      verify(() => mockDataSource.getAllCategories()).called(1);
    });

    test('getCategoryById delegates to localDataSource.getCategoryById', () async {
      when(() => mockDataSource.getCategoryById('cat_skincare_beauty'))
          .thenAnswer((_) async => testCategoryModel);

      final result = await repository.getCategoryById('cat_skincare_beauty');
      expect(result, equals(testCategoryModel));
      verify(() => mockDataSource.getCategoryById('cat_skincare_beauty')).called(1);
    });
  });

  group('GetCategories UseCase', () {
    late MockCategoryRepository mockRepository;
    late GetCategories getCategories;

    setUp(() {
      mockRepository = MockCategoryRepository();
      getCategories = GetCategories(mockRepository);
    });

    test('executes repository.getCategories', () async {
      when(() => mockRepository.getCategories())
          .thenAnswer((_) async => [testCategory]);

      final result = await getCategories();
      expect(result, equals([testCategory]));
      verify(() => mockRepository.getCategories()).called(1);
    });
  });
}

