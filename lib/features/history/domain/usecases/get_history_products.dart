import '../../../products/domain/entities/product.dart';
import '../../../products/domain/repositories/product_repository.dart';

class GetHistoryProducts {
  final ProductRepository repository;

  const GetHistoryProducts(this.repository);

  Future<List<Product>> call() {
    return repository.getHistoryProducts();
  }

  Stream<List<Product>> watch() {
    return repository.watchHistoryProducts();
  }
}

