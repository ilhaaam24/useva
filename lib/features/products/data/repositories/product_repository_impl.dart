import '../../../../core/services/image_service.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';
import '../datasources/product_local_data_source.dart';
import '../models/product_model.dart';

class ProductRepositoryImpl implements ProductRepository {
  final ProductLocalDataSource localDataSource;
  final ImageService? imageService;

  ProductRepositoryImpl(this.localDataSource, {this.imageService});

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
  Future<List<Product>> getHistoryProducts() async {
    return await localDataSource.getHistoryProducts();
  }

  @override
  Stream<List<Product>> watchHistoryProducts() {
    return localDataSource.watchHistoryProducts();
  }

  @override
  Future<List<Product>> searchActiveProducts(String query) async {
    return await localDataSource.searchActiveProducts(query);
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
    if (imageService != null) {
      try {
        final oldProduct = await localDataSource.getProductById(product.id);
        if (oldProduct?.imagePath != null &&
            oldProduct!.imagePath!.isNotEmpty &&
            oldProduct.imagePath != product.imagePath) {
          await imageService!.deleteImage(oldProduct.imagePath);
        }
      } catch (_) {}
    }
    final model = ProductModel.fromEntity(product);
    await localDataSource.updateProduct(model);
  }

  @override
  Future<void> deleteProduct(String id) async {
    if (imageService != null) {
      try {
        final product = await localDataSource.getProductById(id);
        if (product?.imagePath != null && product!.imagePath!.isNotEmpty) {
          await imageService!.deleteImage(product.imagePath);
        }
      } catch (_) {}
    }
    await localDataSource.deleteProduct(id);
  }
}
