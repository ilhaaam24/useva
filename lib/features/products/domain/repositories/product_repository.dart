import '../entities/product.dart';

abstract class ProductRepository {
  /// Mendapatkan semua produk
  Future<List<Product>> getProducts();

  /// Mendengarkan perubahan semua produk secara reaktif
  Stream<List<Product>> watchProducts();

  /// Mendapatkan semua produk aktif (status stored atau in_use)
  Future<List<Product>> getActiveProducts();

  /// Mendengarkan perubahan produk aktif secara reaktif
  Stream<List<Product>> watchActiveProducts();

  /// Mendapatkan semua produk riwayat (status consumed atau discarded)
  Future<List<Product>> getHistoryProducts();

  /// Mendengarkan perubahan produk riwayat secara reaktif
  Stream<List<Product>> watchHistoryProducts();

  /// Mencari produk aktif berdasarkan nama, brand, atau lokasi (SQL LIKE)
  Future<List<Product>> searchActiveProducts(String query);

  /// Mengambil detail satu produk berdasarkan ID
  Future<Product?> getProductById(String id);

  /// Mendengarkan perubahan detail satu produk secara reaktif
  Stream<Product?> watchProductById(String id);

  /// Menambahkan produk baru
  Future<void> addProduct(Product product);

  /// Memperbarui data produk
  Future<void> updateProduct(Product product);

  /// Menghapus produk secara permanen
  Future<void> deleteProduct(String id);
}

