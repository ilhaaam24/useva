import '../entities/category.dart';
import '../repositories/category_repository.dart';

class GetCategories {
  final CategoryRepository repository;

  GetCategories(this.repository);

  Future<List<Category>> call() async {
    return repository.getCategories();
  }

  Stream<List<Category>> watch() {
    return repository.watchCategories();
  }
}

