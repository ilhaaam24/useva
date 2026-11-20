import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/features/categories/domain/entities/category.dart';
import 'package:useva/features/categories/domain/usecases/get_categories.dart';
import 'package:useva/features/dashboard/data/repositories/dashboard_repository_impl.dart';
import 'package:useva/features/dashboard/domain/usecases/get_attention_products.dart';
import 'package:useva/features/dashboard/domain/usecases/get_dashboard_summary.dart';
import 'package:useva/features/dashboard/domain/usecases/get_upcoming_products.dart';
import 'package:useva/features/dashboard/presentation/bloc/dashboard_cubit.dart';
import 'package:useva/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:useva/features/products/domain/entities/product.dart';
import 'package:useva/features/products/domain/repositories/product_repository.dart';
import 'package:useva/features/products/domain/services/date_calculation_service.dart';

class MockProductRepository extends Mock implements ProductRepository {}
class MockGetCategories extends Mock implements GetCategories {}

void main() {
  late MockProductRepository mockProductRepository;
  late MockGetCategories mockGetCategories;
  late DashboardRepositoryImpl dashboardRepository;
  late DashboardCubit cubit;

  final referenceNow = DateTime(2026, 11, 20);
  final categories = [
    Category(
      id: 'cat_food_beverage',
      name: 'Food & Beverage',
      icon: 'fastfood',
      isDefault: true,
      createdAt: DateTime(2026, 1, 1),
    ),
    Category(
      id: 'cat_skincare_beauty',
      name: 'Skincare & Beauty',
      icon: 'spa',
      isDefault: true,
      createdAt: DateTime(2026, 1, 1),
    ),
  ];

  setUp(() {
    mockProductRepository = MockProductRepository();
    mockGetCategories = MockGetCategories();
    dashboardRepository = DashboardRepositoryImpl(
      productRepository: mockProductRepository,
      dateCalculationService: const DateCalculationService(),
    );
    cubit = DashboardCubit(
      dashboardRepository: dashboardRepository,
      getDashboardSummary: GetDashboardSummary(dashboardRepository),
      getAttentionProducts: GetAttentionProducts(dashboardRepository),
      getUpcomingProducts: GetUpcomingProducts(dashboardRepository),
      getCategories: mockGetCategories,
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  test('emits DashboardEmpty when no active products exist', () async {
    when(() => mockGetCategories()).thenAnswer((_) async => categories);
    when(() => mockProductRepository.watchActiveProducts())
        .thenAnswer((_) => Stream.value([]));

    final expectation = expectLater(
      cubit.stream,
      emitsInOrder([
        const DashboardLoading(),
        const DashboardEmpty(),
      ]),
    );

    await cubit.loadDashboard(now: referenceNow);
    await expectation;
  });

  test('emits DashboardLoaded with grouped sections and filters by category', () async {
    final products = [
      Product(
        id: 'p1',
        name: 'Susu Segar',
        categoryId: 'cat_food_beverage',
        expiryDate: DateTime(2026, 11, 19), // overdue
        lifecycleStatus: LifecycleStatus.stored,
        createdAt: DateTime(2026, 11, 10),
        updatedAt: DateTime(2026, 11, 10),
      ),
      Product(
        id: 'p2',
        name: 'Sunscreen',
        categoryId: 'cat_skincare_beauty',
        expiryDate: DateTime(2026, 11, 23), // upcoming 3 days
        lifecycleStatus: LifecycleStatus.inUse,
        createdAt: DateTime(2026, 11, 18),
        updatedAt: DateTime(2026, 11, 18),
      ),
    ];

    when(() => mockGetCategories()).thenAnswer((_) async => categories);
    when(() => mockProductRepository.watchActiveProducts())
        .thenAnswer((_) => Stream.value(products));

    await cubit.loadDashboard(now: referenceNow);
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state, isA<DashboardLoaded>());
    final loaded = cubit.state as DashboardLoaded;
    expect(loaded.summary.totalActive, 2);
    expect(loaded.attentionProducts.length, 1);
    expect(loaded.overdueProducts.length, 1);
    expect(loaded.upcomingProducts.length, 1);
    expect(loaded.recentProducts.first.product.id, 'p2');

    // Filter by skincare category
    cubit.selectCategory('cat_skincare_beauty');
    final filtered = cubit.state as DashboardLoaded;
    expect(filtered.selectedCategoryId, 'cat_skincare_beauty');
    expect(filtered.summary.totalActive, 1);
    expect(filtered.attentionProducts, isEmpty);
    expect(filtered.upcomingProducts.length, 1);
    expect(filtered.upcomingProducts.first.product.name, 'Sunscreen');
  });
}

