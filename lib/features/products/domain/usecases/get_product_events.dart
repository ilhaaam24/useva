import '../entities/product_event.dart';
import '../repositories/product_event_repository.dart';

class GetProductEvents {
  final ProductEventRepository repository;

  GetProductEvents(this.repository);

  Future<List<ProductEvent>> call(String productId) async {
    return repository.getEventsForProduct(productId);
  }

  Stream<List<ProductEvent>> watch(String productId) {
    return repository.watchEventsForProduct(productId);
  }
}

