import '../entities/product.dart';
import '../repositories/product_repository.dart';

class GetProductById {
  final ProductRepository repository;

  GetProductById(this.repository);

  Future<Product?> call(String id) async {
    return repository.getProductById(id);
  }

  Stream<Product?> watch(String id) {
    return repository.watchProductById(id);
  }
}

