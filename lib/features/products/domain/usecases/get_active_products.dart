import '../entities/product.dart';
import '../repositories/product_repository.dart';

class GetActiveProducts {
  final ProductRepository repository;

  GetActiveProducts(this.repository);

  Future<List<Product>> call() async {
    return repository.getActiveProducts();
  }

  Stream<List<Product>> watch() {
    return repository.watchActiveProducts();
  }
}

