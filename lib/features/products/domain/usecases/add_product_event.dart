import '../entities/product_event.dart';
import '../repositories/product_event_repository.dart';

class AddProductEvent {
  final ProductEventRepository repository;

  AddProductEvent(this.repository);

  Future<void> call(ProductEvent event) async {
    return repository.addEvent(event);
  }
}

