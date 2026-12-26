import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/core/di/injection_container.dart';
import 'package:useva/features/categories/domain/entities/category.dart';
import 'package:useva/features/categories/domain/usecases/get_categories.dart';
import 'package:useva/features/dashboard/data/repositories/dashboard_repository_impl.dart';
import 'package:useva/features/dashboard/domain/usecases/get_attention_products.dart';
import 'package:useva/features/dashboard/domain/usecases/get_dashboard_summary.dart';
import 'package:useva/features/dashboard/domain/usecases/get_upcoming_products.dart';
import 'package:useva/features/dashboard/presentation/bloc/dashboard_cubit.dart';
import 'package:useva/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:useva/features/products/domain/entities/product.dart';
import 'package:useva/features/products/domain/repositories/product_repository.dart';
import 'package:useva/features/products/domain/services/date_calculation_service.dart';

class MockProductRepository extends Mock implements ProductRepository {}

class MockGetCategories extends Mock implements GetCategories {}

void main() {
  late MockProductRepository mockProductRepository;
  late MockGetCategories mockGetCategories;
  late DashboardRepositoryImpl dashboardRepository;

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

    if (sl.isRegistered<DashboardCubit>()) {
      sl.unregister<DashboardCubit>();
    }
    sl.registerFactory(
      () => DashboardCubit(
        dashboardRepository: dashboardRepository,
        getDashboardSummary: GetDashboardSummary(dashboardRepository),
        getAttentionProducts: GetAttentionProducts(dashboardRepository),
        getUpcomingProducts: GetUpcomingProducts(dashboardRepository),
        getCategories: mockGetCategories,
      ),
    );
  });

  tearDown(() {
    if (sl.isRegistered<DashboardCubit>()) {
      sl.unregister<DashboardCubit>();
    }
  });

  testWidgets('renders empty state inviting user to add first product', (
    tester,
  ) async {
    when(() => mockGetCategories()).thenAnswer((_) async => categories);
    when(() => mockProductRepository.watchActiveProducts())
        .thenAnswer((_) => Stream.value([]));

    await tester.pumpWidget(
      MaterialApp(home: DashboardScreen(now: referenceNow)),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('dashboard_empty_state')), findsOneWidget);
    expect(find.text('No Active Products Yet'), findsOneWidget);
    expect(find.text('Add Product'), findsOneWidget);
  });

  testWidgets(
    'renders summary card, attention, upcoming, recent sections and filters by category',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final products = [
        Product(
          id: 'p1',
          name: 'Susu UHT',
          categoryId: 'cat_food_beverage',
          expiryDate: DateTime(2026, 11, 18), // overdue
          lifecycleStatus: LifecycleStatus.stored,
          createdAt: DateTime(2026, 11, 10),
          updatedAt: DateTime(2026, 11, 10),
        ),
        Product(
          id: 'p2',
          name: 'Serum Vitamin C',
          categoryId: 'cat_skincare_beauty',
          expiryDate: DateTime(2026, 11, 23), // +3 days
          lifecycleStatus: LifecycleStatus.inUse,
          createdAt: DateTime(2026, 11, 18),
          updatedAt: DateTime(2026, 11, 18),
        ),
      ];

      when(() => mockGetCategories()).thenAnswer((_) async => categories);
      when(() => mockProductRepository.watchActiveProducts())
          .thenAnswer((_) => Stream.value(products));

      await tester.pumpWidget(
        MaterialApp(home: DashboardScreen(now: referenceNow)),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('dashboard_summary_card')), findsOneWidget);
      expect(
        find.byKey(const Key('dashboard_attention_section')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('dashboard_upcoming_section')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('dashboard_recent_section')), findsOneWidget);
      expect(
        find.byKey(const Key('dashboard_safety_disclaimer')),
        findsOneWidget,
      );
      expect(
        find.textContaining(
          'Use First is a reminder, not a product safety guarantee',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('EXP date has passed'), findsWidgets);
      expect(find.textContaining('EXP in 3 days'), findsWidgets);

      // Tap Skincare & Beauty filter chip
      await tester.tap(find.text('Skincare & Beauty'));
      await tester.pumpAndSettle();

      // Attention section (which only had Susu UHT from food category) should hide
      expect(
        find.byKey(const Key('dashboard_attention_section')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('dashboard_upcoming_section')),
        findsOneWidget,
      );
      expect(find.text('Serum Vitamin C'), findsWidgets);
    },
  );

  testWidgets(
    'orders priority products vertically: overdue before due-today before upcoming',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final products = [
        // Undated product
        Product(
          id: 'p_undated',
          name: 'Spons Dapur',
          categoryId: 'cat_food_beverage',
          lifecycleStatus: LifecycleStatus.stored,
          createdAt: DateTime(2026, 11, 19),
          updatedAt: DateTime(2026, 11, 19),
        ),
        // Upcoming +4 days
        Product(
          id: 'p_upcoming',
          name: 'Yogurt Plain',
          categoryId: 'cat_food_beverage',
          expiryDate: DateTime(2026, 11, 24),
          lifecycleStatus: LifecycleStatus.stored,
          createdAt: DateTime(2026, 11, 18),
          updatedAt: DateTime(2026, 11, 18),
        ),
        // Due today (PAO ends today)
        Product(
          id: 'p_today',
          name: 'Toner Cica',
          categoryId: 'cat_skincare_beauty',
          openedDate: DateTime(2026, 5, 20),
          paoValue: 6,
          paoUnit: PaoUnit.month,
          lifecycleStatus: LifecycleStatus.inUse,
          createdAt: DateTime(2026, 11, 17),
          updatedAt: DateTime(2026, 11, 17),
        ),
        // Overdue -2 days
        Product(
          id: 'p_overdue',
          name: 'Keju Parut',
          categoryId: 'cat_food_beverage',
          expiryDate: DateTime(2026, 11, 18),
          lifecycleStatus: LifecycleStatus.stored,
          createdAt: DateTime(2026, 11, 16),
          updatedAt: DateTime(2026, 11, 16),
        ),
      ];

      when(() => mockGetCategories()).thenAnswer((_) async => categories);
      when(() => mockProductRepository.watchActiveProducts())
          .thenAnswer((_) => Stream.value(products));

      await tester.pumpWidget(
        MaterialApp(home: DashboardScreen(now: referenceNow)),
      );
      await tester.pumpAndSettle();

      final attentionSection = find.byKey(
        const Key('dashboard_attention_section'),
      );
      final upcomingSection = find.byKey(
        const Key('dashboard_upcoming_section'),
      );

      final overdueFinder = find.descendant(
        of: attentionSection,
        matching: find.text('Keju Parut'),
      );
      final todayFinder = find.descendant(
        of: attentionSection,
        matching: find.text('Toner Cica'),
      );
      final upcomingFinder = find.descendant(
        of: upcomingSection,
        matching: find.text('Yogurt Plain'),
      );

      expect(overdueFinder, findsOneWidget);
      expect(todayFinder, findsOneWidget);
      expect(upcomingFinder, findsOneWidget);

      // Overdue must appear above due-today, and due-today above upcoming
      expect(
        tester.getTopLeft(overdueFinder).dy,
        lessThan(tester.getTopLeft(todayFinder).dy),
      );
      expect(
        tester.getTopLeft(todayFinder).dy,
        lessThan(tester.getTopLeft(upcomingFinder).dy),
      );

      // Undated product must NOT be in attention or upcoming
      expect(
        find.descendant(
          of: attentionSection,
          matching: find.text('Spons Dapur'),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: upcomingSection,
          matching: find.text('Spons Dapur'),
        ),
        findsNothing,
      );
    },
  );

  testWidgets(
    'interactive summary filters, freshness bar, collapsible sections, and dark mode work cleanly',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final products = [
        Product(
          id: 'p_stored_overdue',
          name: 'Susu UHT',
          categoryId: 'cat_food_beverage',
          expiryDate: DateTime(2026, 11, 18), // overdue, stored
          lifecycleStatus: LifecycleStatus.stored,
          createdAt: DateTime(2026, 11, 10),
          updatedAt: DateTime(2026, 11, 10),
        ),
        Product(
          id: 'p_inuse_upcoming',
          name: 'Serum Vitamin C',
          categoryId: 'cat_skincare_beauty',
          expiryDate: DateTime(2026, 11, 23), // +3 days, inUse
          lifecycleStatus: LifecycleStatus.inUse,
          createdAt: DateTime(2026, 11, 18),
          updatedAt: DateTime(2026, 11, 18),
        ),
        Product(
          id: 'p_inuse_safe',
          name: 'Moisturizer Ceramide',
          categoryId: 'cat_skincare_beauty',
          expiryDate: DateTime(2027, 6, 1), // safe, inUse
          lifecycleStatus: LifecycleStatus.inUse,
          createdAt: DateTime(2026, 11, 19),
          updatedAt: DateTime(2026, 11, 19),
        ),
      ];

      when(() => mockGetCategories()).thenAnswer((_) async => categories);
      when(() => mockProductRepository.watchActiveProducts())
          .thenAnswer((_) => Stream.value(products));

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: DashboardScreen(now: referenceNow),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Freshness bar & real percentage (1 safe of 3 = 33% Aman)
      expect(find.byKey(const Key('dashboard_freshness_bar')), findsOneWidget);
      expect(find.text('33% Safe'), findsOneWidget);

      // 2. Tap "In Use" metric tile -> filters out Stored product (Susu UHT)
      await tester.tap(find.byKey(const Key('summary_metric_in_use')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('dashboard_active_metric_filter_strip')),
        findsOneWidget,
      );
      expect(find.text('Showing: In Use'), findsOneWidget);
      expect(
        find.byKey(const Key('dashboard_attention_section')),
        findsNothing,
      );
      expect(find.text('Susu UHT'), findsNothing);
      expect(find.text('Serum Vitamin C'), findsWidgets);

      // 3. Reset filter -> all products return
      await tester.tap(
        find.byKey(const Key('dashboard_clear_metric_filter_button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('dashboard_active_metric_filter_strip')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('dashboard_attention_section')),
        findsOneWidget,
      );

      // 4. Tap "1 Perlu Perhatian" pill -> filters strictly to urgent products
      await tester.tap(find.byKey(const Key('summary_pill_attention')));
      await tester.pumpAndSettle();
      expect(find.text('Showing: Needs Attention'), findsOneWidget);
      expect(
        find.byKey(const Key('dashboard_attention_section')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('dashboard_upcoming_section')), findsNothing);

      // 5. Collapse Attention section header
      await tester.tap(find.byKey(const Key('attention_section_header')));
      await tester.pumpAndSettle();
      // Re-expand Attention section header
      await tester.tap(find.byKey(const Key('attention_section_header')));
      await tester.pumpAndSettle();
      expect(find.text('Susu UHT'), findsWidgets);
    },
  );
}
