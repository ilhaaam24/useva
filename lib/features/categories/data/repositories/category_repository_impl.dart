import '../../domain/entities/category.dart';
import '../../domain/repositories/category_repository.dart';
import '../datasources/category_local_data_source.dart';
import '../models/category_model.dart';

class CategoryRepositoryImpl implements CategoryRepository {
  final CategoryLocalDataSource localDataSource;

  CategoryRepositoryImpl(this.localDataSource);

  @override
  Future<List<Category>> getCategories() async {
    return await localDataSource.getAllCategories();
  }

  @override
  Stream<List<Category>> watchCategories() {
    return localDataSource.watchAllCategories();
  }

  @override
  Future<Category?> getCategoryById(String id) async {
    return await localDataSource.getCategoryById(id);
  }

  @override
  Future<void> saveCategory(Category category) async {
    await localDataSource.upsertCategory(CategoryModel.fromEntity(category));
  }

  @override
  Future<void> deleteCustomCategory(String id) async {
    await localDataSource.deleteCustomCategory(id);
  }
}
