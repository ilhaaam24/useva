import '../entities/product_event.dart';

abstract class ProductEventRepository {
  Future<void> addEvent(ProductEvent event);
  Future<List<ProductEvent>> getEventsForProduct(String productId);
  Stream<List<ProductEvent>> watchEventsForProduct(String productId);
}

