import '../entities/category.dart';

abstract class CategoryRepository {
  Future<List<Category>> getCategories();
  Stream<List<Category>> watchCategories();
  Future<Category?> getCategoryById(String id);
  Future<void> saveCategory(Category category);
  Future<void> deleteCustomCategory(String id);
}
