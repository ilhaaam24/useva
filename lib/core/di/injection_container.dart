import 'package:get_it/get_it.dart';
import '../../features/calendar/domain/usecases/get_products_by_date_range.dart';
import '../../features/calendar/presentation/bloc/calendar_cubit.dart';
import '../../features/categories/data/datasources/category_local_data_source.dart';
import '../../features/categories/data/repositories/category_repository_impl.dart';
import '../../features/categories/domain/repositories/category_repository.dart';
import '../../features/categories/domain/usecases/delete_category.dart';
import '../../features/categories/domain/usecases/get_categories.dart';
import '../../features/categories/domain/usecases/save_category.dart';
import '../../features/categories/presentation/bloc/manage_categories_cubit.dart';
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
import '../../features/products/domain/services/barcode_lookup_service.dart';
import '../../features/products/domain/services/consumption_duration_service.dart';
import '../../features/products/domain/services/date_calculation_service.dart';
import '../../features/products/domain/services/expiry_date_parser.dart';
import '../../features/products/domain/services/expiry_ocr_service.dart';
import '../../features/products/domain/usecases/add_product.dart';
import '../../features/products/domain/usecases/add_product_event.dart';
import '../../features/products/domain/usecases/decrease_product_quantity.dart';
import '../../features/products/domain/usecases/delete_product.dart';
import '../../features/products/domain/usecases/get_active_products.dart';
import '../../features/products/domain/usecases/get_all_products.dart';
import '../../features/products/domain/usecases/get_product_by_id.dart';
import '../../features/products/domain/usecases/get_product_events.dart';
import '../../features/products/domain/usecases/mark_product_as_consumed.dart';
import '../../features/products/domain/usecases/mark_product_as_discarded.dart';
import '../../features/products/domain/usecases/mark_product_as_opened.dart';
import '../../features/products/domain/usecases/search_products.dart';
import '../../features/products/domain/usecases/update_product.dart';
import '../../features/products/presentation/bloc/add_product_cubit.dart';
import '../../features/products/presentation/bloc/edit_product_cubit.dart';
import '../../features/products/presentation/bloc/product_detail_cubit.dart';
import '../../features/products/presentation/bloc/product_filter_cubit.dart';
import '../../features/products/presentation/bloc/product_list_cubit.dart';
import '../../features/reminders/data/datasources/reminder_local_data_source.dart';
import '../../features/reminders/data/repositories/reminder_repository_impl.dart';
import '../../features/reminders/domain/repositories/reminder_repository.dart';
import '../../features/reminders/domain/services/reminder_service.dart';
import '../../features/settings/data/datasources/settings_local_data_source.dart';
import '../../features/settings/data/repositories/settings_repository_impl.dart';
import '../../features/settings/domain/repositories/settings_repository.dart';
import '../../features/settings/domain/services/backup_service.dart';
import '../../features/settings/presentation/bloc/settings_cubit.dart';
import '../../features/settings/presentation/bloc/theme_cubit.dart';
import '../../features/shopping_list/data/datasources/shopping_list_local_data_source.dart';
import '../../features/shopping_list/data/repositories/shopping_list_repository_impl.dart';
import '../../features/shopping_list/domain/repositories/shopping_list_repository.dart';
import '../../features/shopping_list/domain/usecases/add_to_shopping_list.dart';
import '../../features/shopping_list/domain/usecases/create_product_from_shopping_item.dart';
import '../../features/shopping_list/domain/usecases/get_shopping_list.dart';
import '../../features/shopping_list/domain/usecases/remove_shopping_item.dart';
import '../../features/shopping_list/domain/usecases/toggle_shopping_item.dart';
import '../../features/shopping_list/presentation/bloc/shopping_list_cubit.dart';
import '../../features/templates/data/datasources/product_template_local_data_source.dart';
import '../../features/templates/data/repositories/product_template_repository_impl.dart';
import '../../features/templates/domain/repositories/product_template_repository.dart';
import '../../features/templates/domain/usecases/create_product_from_template.dart';
import '../../features/templates/domain/usecases/delete_template.dart';
import '../../features/templates/domain/usecases/get_templates.dart';
import '../../features/templates/domain/usecases/save_as_template.dart';
import '../../features/templates/presentation/bloc/template_list_cubit.dart';
import '../database/app_database.dart';
import '../services/home_widget_sync_service.dart';
import '../services/image_service.dart';
import '../services/notification_service.dart';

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
  if (!sl.isRegistered<HomeWidgetSyncService>()) {
    sl.registerLazySingleton<HomeWidgetSyncService>(
      () => HomeWidgetSyncService(),
    );
  }
  if (!sl.isRegistered<NotificationService>()) {
    sl.registerLazySingleton<NotificationService>(
      () => FlutterNotificationService(),
    );
  }
  if (!sl.isRegistered<DateCalculationService>()) {
    sl.registerLazySingleton<DateCalculationService>(
      () => const DateCalculationService(),
    );
  }
  if (!sl.isRegistered<ConsumptionDurationService>()) {
    sl.registerLazySingleton<ConsumptionDurationService>(
      () => const ConsumptionDurationService(),
    );
  }
  if (!sl.isRegistered<ExpiryDateParser>()) {
    sl.registerLazySingleton<ExpiryDateParser>(() => const ExpiryDateParser());
  }
  if (!sl.isRegistered<ExpiryOcrService>()) {
    sl.registerLazySingleton<ExpiryOcrService>(
      () => MlKitExpiryOcrService(parser: sl()),
    );
  }
  if (!sl.isRegistered<BarcodeLookupService>()) {
    sl.registerLazySingleton<BarcodeLookupService>(
      () => BarcodeLookupService(),
    );
  }

  // ==========================================
  // Features - Settings
  // ==========================================
  if (!sl.isRegistered<SettingsLocalDataSource>()) {
    sl.registerLazySingleton<SettingsLocalDataSource>(
      () => SettingsLocalDataSourceImpl(sl()),
    );
  }
  if (!sl.isRegistered<SettingsRepository>()) {
    sl.registerLazySingleton<SettingsRepository>(
      () => SettingsRepositoryImpl(sl()),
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

  // ==========================================
  // Features - Reminders
  // ==========================================
  if (!sl.isRegistered<ReminderLocalDataSource>()) {
    sl.registerLazySingleton<ReminderLocalDataSource>(
      () => ReminderLocalDataSourceImpl(sl()),
    );
  }
  if (!sl.isRegistered<ReminderRepository>()) {
    sl.registerLazySingleton<ReminderRepository>(
      () => ReminderRepositoryImpl(sl()),
    );
  }
  if (!sl.isRegistered<ReminderService>()) {
    sl.registerLazySingleton<ReminderService>(
      () => ReminderService(
        notificationService: sl(),
        reminderRepository: sl(),
        settingsRepository: sl(),
        productRepository: sl(),
        dateCalculationService: sl(),
      ),
    );
  }

  // Settings Cubit & Theme/Backup Services
  if (!sl.isRegistered<ThemeCubit>()) {
    sl.registerLazySingleton<ThemeCubit>(() => ThemeCubit());
  }
  if (!sl.isRegistered<BackupService>()) {
    sl.registerLazySingleton<BackupService>(() => BackupService(sl()));
  }
  if (!sl.isRegistered<SettingsCubit>()) {
    sl.registerFactory(
      () => SettingsCubit(
        settingsRepository: sl(),
        notificationService: sl(),
        reminderService: sl(),
        themeCubit: sl(),
        backupService: sl(),
      ),
    );
  }

  // Product Use cases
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
  if (!sl.isRegistered<SearchProducts>()) {
    sl.registerLazySingleton(() => SearchProducts(sl()));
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
        reminderService: sl(),
      ),
    );
  }
  if (!sl.isRegistered<MarkProductAsConsumed>()) {
    sl.registerLazySingleton(
      () => MarkProductAsConsumed(
        productRepository: sl(),
        productEventRepository: sl(),
        reminderService: sl(),
      ),
    );
  }
  if (!sl.isRegistered<MarkProductAsDiscarded>()) {
    sl.registerLazySingleton(
      () => MarkProductAsDiscarded(
        productRepository: sl(),
        productEventRepository: sl(),
        reminderService: sl(),
      ),
    );
  }
  if (!sl.isRegistered<DecreaseProductQuantity>()) {
    sl.registerLazySingleton(
      () => DecreaseProductQuantity(
        productRepository: sl(),
        productEventRepository: sl(),
      ),
    );
  }

  // Product Blocs / Cubits
  if (!sl.isRegistered<ProductListCubit>()) {
    sl.registerFactory(() => ProductListCubit(getActiveProducts: sl()));
  }
  if (!sl.isRegistered<ProductFilterCubit>()) {
    sl.registerFactory(
      () => ProductFilterCubit(dateCalculationService: sl()),
    );
  }
  if (!sl.isRegistered<AddProductCubit>()) {
    sl.registerFactory(
      () => AddProductCubit(
        addProduct: sl(),
        addProductEvent: sl(),
        reminderService: sl(),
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
        decreaseProductQuantity: sl(),
        reminderService: sl(),
        saveAsTemplate: sl(),
        addToShoppingList: sl(),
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
        reminderService: sl(),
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
  if (!sl.isRegistered<SaveCategory>()) {
    sl.registerLazySingleton(() => SaveCategory(sl()));
  }
  if (!sl.isRegistered<DeleteCategory>()) {
    sl.registerLazySingleton(() => DeleteCategory(sl()));
  }
  if (!sl.isRegistered<ManageCategoriesCubit>()) {
    sl.registerFactory(
      () => ManageCategoriesCubit(
        categoryRepository: sl(),
        saveCategory: sl(),
        deleteCategory: sl(),
      ),
    );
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
        homeWidgetSyncService: sl(),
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
  // Features - Product Templates (Sprint 10)
  // ==========================================
  if (!sl.isRegistered<ProductTemplateLocalDataSource>()) {
    sl.registerLazySingleton<ProductTemplateLocalDataSource>(
      () => ProductTemplateLocalDataSourceImpl(sl()),
    );
  }
  if (!sl.isRegistered<ProductTemplateRepository>()) {
    sl.registerLazySingleton<ProductTemplateRepository>(
      () => ProductTemplateRepositoryImpl(sl()),
    );
  }
  if (!sl.isRegistered<SaveAsTemplate>()) {
    sl.registerLazySingleton(() => SaveAsTemplate(sl()));
  }
  if (!sl.isRegistered<GetTemplates>()) {
    sl.registerLazySingleton(() => GetTemplates(sl()));
  }
  if (!sl.isRegistered<DeleteTemplate>()) {
    sl.registerLazySingleton(() => DeleteTemplate(sl()));
  }
  if (!sl.isRegistered<CreateProductFromTemplate>()) {
    sl.registerLazySingleton(() => CreateProductFromTemplate());
  }
  if (!sl.isRegistered<TemplateListCubit>()) {
    sl.registerFactory(
      () => TemplateListCubit(
        getTemplates: sl(),
        deleteTemplate: sl(),
        getCategories: sl(),
      ),
    );
  }

  // ==========================================
  // Features - Shopping List (Sprint 12)
  // ==========================================
  if (!sl.isRegistered<ShoppingListLocalDataSource>()) {
    sl.registerLazySingleton<ShoppingListLocalDataSource>(
      () => ShoppingListLocalDataSourceImpl(sl()),
    );
  }
  if (!sl.isRegistered<ShoppingListRepository>()) {
    sl.registerLazySingleton<ShoppingListRepository>(
      () => ShoppingListRepositoryImpl(sl()),
    );
  }
  if (!sl.isRegistered<AddToShoppingList>()) {
    sl.registerLazySingleton(() => AddToShoppingList(sl()));
  }
  if (!sl.isRegistered<GetShoppingList>()) {
    sl.registerLazySingleton(() => GetShoppingList(sl()));
  }
  if (!sl.isRegistered<ToggleShoppingItem>()) {
    sl.registerLazySingleton(() => ToggleShoppingItem(sl()));
  }
  if (!sl.isRegistered<RemoveShoppingItem>()) {
    sl.registerLazySingleton(() => RemoveShoppingItem(sl()));
  }
  if (!sl.isRegistered<CreateProductFromShoppingItem>()) {
    sl.registerLazySingleton(() => CreateProductFromShoppingItem());
  }
  if (!sl.isRegistered<ShoppingListCubit>()) {
    sl.registerFactory(
      () => ShoppingListCubit(
        getShoppingList: sl(),
        addToShoppingList: sl(),
        toggleShoppingItem: sl(),
        removeShoppingItem: sl(),
        getCategories: sl(),
      ),
    );
  }

  // ==========================================
  // Features - Calendar View (Sprint 13)
  // ==========================================
  if (!sl.isRegistered<GetProductsByDateRange>()) {
    sl.registerLazySingleton(
      () => GetProductsByDateRange(
        productRepository: sl(),
        dateCalculationService: sl(),
      ),
    );
  }
  if (!sl.isRegistered<CalendarCubit>()) {
    sl.registerFactory(
      () => CalendarCubit(
        productRepository: sl(),
        getProductsByDateRange: sl(),
        getCategories: sl(),
      ),
    );
  }
}
