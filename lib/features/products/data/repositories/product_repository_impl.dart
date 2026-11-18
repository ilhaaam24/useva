import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';
import '../datasources/product_local_data_source.dart';
import '../models/product_model.dart';

class ProductRepositoryImpl implements ProductRepository {
  final ProductLocalDataSource localDataSource;

  ProductRepositoryImpl(this.localDataSource);

  @override
  Future<List<Product>> getProducts() async {
    return await localDataSource.getAllProducts();
  }

  @override
  Stream<List<Product>> watchProducts() {
    return localDataSource.watchAllProducts();
  }

  @override
  Future<List<Product>> getActiveProducts() async {
    return await localDataSource.getActiveProducts();
  }

  @override
  Stream<List<Product>> watchActiveProducts() {
    return localDataSource.watchActiveProducts();
  }

  @override
  Future<Product?> getProductById(String id) async {
    return await localDataSource.getProductById(id);
  }

  @override
  Stream<Product?> watchProductById(String id) {
    return localDataSource.watchProductById(id);
  }

  @override
  Future<void> addProduct(Product product) async {
    final model = ProductModel.fromEntity(product);
    await localDataSource.insertProduct(model);
  }

  @override
  Future<void> updateProduct(Product product) async {
    final model = ProductModel.fromEntity(product);
    await localDataSource.updateProduct(model);
  }

  @override
  Future<void> deleteProduct(String id) async {
    await localDataSource.deleteProduct(id);
  }
}

