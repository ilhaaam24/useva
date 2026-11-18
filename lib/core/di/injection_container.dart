import 'package:get_it/get_it.dart';
import '../../features/categories/data/datasources/category_local_data_source.dart';
import '../../features/categories/data/repositories/category_repository_impl.dart';
import '../../features/categories/domain/repositories/category_repository.dart';
import '../../features/categories/domain/usecases/get_categories.dart';
import '../../features/products/data/datasources/product_local_data_source.dart';
import '../../features/products/data/repositories/product_repository_impl.dart';
import '../../features/products/domain/repositories/product_repository.dart';
import '../../features/products/domain/usecases/add_product.dart';
import '../../features/products/domain/usecases/delete_product.dart';
import '../../features/products/domain/usecases/get_active_products.dart';
import '../../features/products/domain/usecases/get_all_products.dart';
import '../../features/products/domain/usecases/get_product_by_id.dart';
import '../../features/products/domain/usecases/update_product.dart';
import '../../features/products/presentation/bloc/add_product_cubit.dart';
import '../../features/products/presentation/bloc/edit_product_cubit.dart';
import '../../features/products/presentation/bloc/product_detail_cubit.dart';
import '../../features/products/presentation/bloc/product_list_cubit.dart';
import '../database/app_database.dart';

final sl = GetIt.instance;

Future<void> init() async {
  // ==========================================
  // Core & Database
  // ==========================================
  if (!sl.isRegistered<AppDatabase>()) {
    sl.registerLazySingleton<AppDatabase>(() => AppDatabase());
  }

  // ==========================================
  // Features - Products
  // ==========================================
  if (!sl.isRegistered<ProductLocalDataSource>()) {
    sl.registerLazySingleton<ProductLocalDataSource>(
      () => ProductLocalDataSourceImpl(sl()),
    );
  }

  if (!sl.isRegistered<ProductRepository>()) {
    sl.registerLazySingleton<ProductRepository>(
      () => ProductRepositoryImpl(sl()),
    );
  }

  // Use cases
  if (!sl.isRegistered<AddProduct>()) {
    sl.registerLazySingleton(() => AddProduct(sl()));
  }
  if (!sl.isRegistered<UpdateProduct>()) {
    sl.registerLazySingleton(() => UpdateProduct(sl()));
  }
  if (!sl.isRegistered<DeleteProduct>()) {
    sl.registerLazySingleton(() => DeleteProduct(sl()));
  }
  if (!sl.isRegistered<GetAllProducts>()) {
    sl.registerLazySingleton(() => GetAllProducts(sl()));
  }
  if (!sl.isRegistered<GetActiveProducts>()) {
    sl.registerLazySingleton(() => GetActiveProducts(sl()));
  }
  if (!sl.isRegistered<GetProductById>()) {
    sl.registerLazySingleton(() => GetProductById(sl()));
  }

  // Blocs / Cubits
  if (!sl.isRegistered<ProductListCubit>()) {
    sl.registerFactory(() => ProductListCubit(getActiveProducts: sl()));
  }
  if (!sl.isRegistered<AddProductCubit>()) {
    sl.registerFactory(() => AddProductCubit(addProduct: sl()));
  }
  if (!sl.isRegistered<ProductDetailCubit>()) {
    sl.registerFactory(
      () => ProductDetailCubit(
        getProductById: sl(),
        getCategories: sl(),
      ),
    );
  }
  if (!sl.isRegistered<EditProductCubit>()) {
    sl.registerFactory(
      () => EditProductCubit(
        getProductById: sl(),
        getCategories: sl(),
        updateProduct: sl(),
      ),
    );
  }

  // ==========================================
  // Features - Categories
  // ==========================================
  if (!sl.isRegistered<CategoryLocalDataSource>()) {
    sl.registerLazySingleton<CategoryLocalDataSource>(
      () => CategoryLocalDataSourceImpl(sl()),
    );
  }

  if (!sl.isRegistered<CategoryRepository>()) {
    sl.registerLazySingleton<CategoryRepository>(
      () => CategoryRepositoryImpl(sl()),
    );
  }

  if (!sl.isRegistered<GetCategories>()) {
    sl.registerLazySingleton(() => GetCategories(sl()));
  }

  // ==========================================
  // Features - Dashboard
  // ==========================================

  // ==========================================
  // Features - Reminders
  // ==========================================

  // ==========================================
  // Features - History
  // ==========================================

  // ==========================================
  // Features - Settings
  // ==========================================
}
