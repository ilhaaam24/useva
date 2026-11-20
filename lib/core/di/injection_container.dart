import 'package:get_it/get_it.dart';
import '../../features/categories/data/datasources/category_local_data_source.dart';
import '../../features/categories/data/repositories/category_repository_impl.dart';
import '../../features/categories/domain/repositories/category_repository.dart';
import '../../features/categories/domain/usecases/get_categories.dart';
import '../../features/dashboard/data/repositories/dashboard_repository_impl.dart';
import '../../features/dashboard/domain/repositories/dashboard_repository.dart';
import '../../features/dashboard/domain/usecases/get_attention_products.dart';
import '../../features/dashboard/domain/usecases/get_dashboard_summary.dart';
import '../../features/dashboard/domain/usecases/get_upcoming_products.dart';
import '../../features/dashboard/presentation/bloc/dashboard_cubit.dart';
import '../../features/history/domain/usecases/get_history_products.dart';
import '../../features/history/presentation/bloc/history_cubit.dart';
import '../../features/products/data/datasources/product_event_local_data_source.dart';
import '../../features/products/data/datasources/product_local_data_source.dart';
import '../../features/products/data/repositories/product_event_repository_impl.dart';
import '../../features/products/data/repositories/product_repository_impl.dart';
import '../../features/products/domain/repositories/product_event_repository.dart';
import '../../features/products/domain/repositories/product_repository.dart';
import '../../features/products/domain/services/date_calculation_service.dart';
import '../../features/products/domain/usecases/add_product.dart';
import '../../features/products/domain/usecases/add_product_event.dart';
import '../../features/products/domain/usecases/delete_product.dart';
import '../../features/products/domain/usecases/get_active_products.dart';
import '../../features/products/domain/usecases/get_all_products.dart';
import '../../features/products/domain/usecases/get_product_by_id.dart';
import '../../features/products/domain/usecases/get_product_events.dart';
import '../../features/products/domain/usecases/mark_product_as_consumed.dart';
import '../../features/products/domain/usecases/mark_product_as_discarded.dart';
import '../../features/products/domain/usecases/mark_product_as_opened.dart';
import '../../features/products/domain/usecases/update_product.dart';
import '../../features/products/presentation/bloc/add_product_cubit.dart';
import '../../features/products/presentation/bloc/edit_product_cubit.dart';
import '../../features/products/presentation/bloc/product_detail_cubit.dart';
import '../../features/products/presentation/bloc/product_list_cubit.dart';
import '../database/app_database.dart';
import '../services/image_service.dart';

final sl = GetIt.instance;

Future<void> init() async {
  // ==========================================
  // Core & Database
  // ==========================================
  if (!sl.isRegistered<AppDatabase>()) {
    sl.registerLazySingleton<AppDatabase>(() => AppDatabase());
  }
  if (!sl.isRegistered<ImageService>()) {
    sl.registerLazySingleton<ImageService>(() => ImageService());
  }
  if (!sl.isRegistered<DateCalculationService>()) {
    sl.registerLazySingleton<DateCalculationService>(
      () => const DateCalculationService(),
    );
  }

  // ==========================================
  // Features - Products
  // ==========================================
  if (!sl.isRegistered<ProductLocalDataSource>()) {
    sl.registerLazySingleton<ProductLocalDataSource>(
      () => ProductLocalDataSourceImpl(sl()),
    );
  }
  if (!sl.isRegistered<ProductEventLocalDataSource>()) {
    sl.registerLazySingleton<ProductEventLocalDataSource>(
      () => ProductEventLocalDataSourceImpl(sl()),
    );
  }

  if (!sl.isRegistered<ProductRepository>()) {
    sl.registerLazySingleton<ProductRepository>(
      () => ProductRepositoryImpl(sl(), imageService: sl()),
    );
  }
  if (!sl.isRegistered<ProductEventRepository>()) {
    sl.registerLazySingleton<ProductEventRepository>(
      () => ProductEventRepositoryImpl(sl()),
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
  if (!sl.isRegistered<AddProductEvent>()) {
    sl.registerLazySingleton(() => AddProductEvent(sl()));
  }
  if (!sl.isRegistered<GetProductEvents>()) {
    sl.registerLazySingleton(() => GetProductEvents(sl()));
  }
  if (!sl.isRegistered<MarkProductAsOpened>()) {
    sl.registerLazySingleton(
      () => MarkProductAsOpened(
        productRepository: sl(),
        productEventRepository: sl(),
        dateCalculationService: sl(),
      ),
    );
  }
  if (!sl.isRegistered<MarkProductAsConsumed>()) {
    sl.registerLazySingleton(
      () => MarkProductAsConsumed(
        productRepository: sl(),
        productEventRepository: sl(),
      ),
    );
  }
  if (!sl.isRegistered<MarkProductAsDiscarded>()) {
    sl.registerLazySingleton(
      () => MarkProductAsDiscarded(
        productRepository: sl(),
        productEventRepository: sl(),
      ),
    );
  }

  // Blocs / Cubits
  if (!sl.isRegistered<ProductListCubit>()) {
    sl.registerFactory(() => ProductListCubit(getActiveProducts: sl()));
  }
  if (!sl.isRegistered<AddProductCubit>()) {
    sl.registerFactory(
      () => AddProductCubit(
        addProduct: sl(),
        addProductEvent: sl(),
      ),
    );
  }
  if (!sl.isRegistered<ProductDetailCubit>()) {
    sl.registerFactory(
      () => ProductDetailCubit(
        getProductById: sl(),
        getCategories: sl(),
        deleteProduct: sl(),
        getProductEvents: sl(),
        markProductAsOpened: sl(),
        markProductAsConsumed: sl(),
        markProductAsDiscarded: sl(),
      ),
    );
  }
  if (!sl.isRegistered<EditProductCubit>()) {
    sl.registerFactory(
      () => EditProductCubit(
        getProductById: sl(),
        getCategories: sl(),
        updateProduct: sl(),
        addProductEvent: sl(),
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
  if (!sl.isRegistered<DashboardRepository>()) {
    sl.registerLazySingleton<DashboardRepository>(
      () => DashboardRepositoryImpl(
        productRepository: sl(),
        dateCalculationService: sl(),
      ),
    );
  }
  if (!sl.isRegistered<GetDashboardSummary>()) {
    sl.registerLazySingleton(() => GetDashboardSummary(sl()));
  }
  if (!sl.isRegistered<GetAttentionProducts>()) {
    sl.registerLazySingleton(() => GetAttentionProducts(sl()));
  }
  if (!sl.isRegistered<GetUpcomingProducts>()) {
    sl.registerLazySingleton(() => GetUpcomingProducts(sl()));
  }
  if (!sl.isRegistered<DashboardCubit>()) {
    sl.registerFactory(
      () => DashboardCubit(
        dashboardRepository: sl(),
        getDashboardSummary: sl(),
        getAttentionProducts: sl(),
        getUpcomingProducts: sl(),
        getCategories: sl(),
      ),
    );
  }

  // ==========================================
  // Features - History
  // ==========================================
  if (!sl.isRegistered<GetHistoryProducts>()) {
    sl.registerLazySingleton(() => GetHistoryProducts(sl()));
  }
  if (!sl.isRegistered<HistoryCubit>()) {
    sl.registerFactory(
      () => HistoryCubit(
        getHistoryProducts: sl(),
        getCategories: sl(),
      ),
    );
  }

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
