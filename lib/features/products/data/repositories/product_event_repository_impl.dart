import '../../domain/entities/product_event.dart';
import '../../domain/repositories/product_event_repository.dart';
import '../datasources/product_event_local_data_source.dart';
import '../models/product_event_model.dart';

class ProductEventRepositoryImpl implements ProductEventRepository {
  final ProductEventLocalDataSource localDataSource;

  ProductEventRepositoryImpl(this.localDataSource);

  @override
  Future<void> addEvent(ProductEvent event) async {
    final model = ProductEventModel.fromEntity(event);
    await localDataSource.insertEvent(model);
  }

  @override
  Future<List<ProductEvent>> getEventsForProduct(String productId) async {
    return await localDataSource.getEventsForProduct(productId);
  }

  @override
  Stream<List<ProductEvent>> watchEventsForProduct(String productId) {
    return localDataSource.watchEventsForProduct(productId);
  }
}

