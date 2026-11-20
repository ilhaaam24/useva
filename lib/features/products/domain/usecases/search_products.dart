import '../entities/product.dart';
import '../repositories/product_repository.dart';

class SearchProducts {
  final ProductRepository repository;

  const SearchProducts(this.repository);

  Future<List<Product>> call(String query) {
    return repository.searchActiveProducts(query);
  }
}

