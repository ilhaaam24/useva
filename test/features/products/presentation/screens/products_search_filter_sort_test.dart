import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/core/di/injection_container.dart';
import 'package:useva/features/categories/domain/entities/category.dart';
import 'package:useva/features/categories/domain/usecases/get_categories.dart';
import 'package:useva/features/products/domain/entities/product.dart';
import 'package:useva/features/products/domain/services/date_calculation_service.dart';
import 'package:useva/features/products/domain/usecases/get_active_products.dart';
import 'package:useva/features/products/presentation/bloc/product_filter_cubit.dart';
import 'package:useva/features/products/presentation/bloc/product_list_cubit.dart';
import 'package:useva/features/products/presentation/screens/products_screen.dart';
import 'package:useva/features/products/presentation/widgets/product_list_card.dart';

class MockGetActiveProducts extends Mock implements GetActiveProducts {}
class MockGetCategories extends Mock implements GetCategories {}

void main() {
  late MockGetActiveProducts mockGetActiveProducts;
  late MockGetCategories mockGetCategories;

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

  final products = [
    Product(
      id: 'p1',
      name: 'Alpha Milk',
      categoryId: 'cat_food_beverage',
      expiryDate: DateTime(2026, 11, 22), // expiringSoon
      lifecycleStatus: LifecycleStatus.stored,
      createdAt: DateTime(2026, 11, 10),
      updatedAt: DateTime(2026, 11, 10),
    ),
    Product(
      id: 'p2',
      name: 'Zeta Cleanser',
      categoryId: 'cat_skincare_beauty',
      expiryDate: DateTime(2027, 8, 1), // ok
      lifecycleStatus: LifecycleStatus.inUse,
      createdAt: DateTime(2026, 11, 19),
      updatedAt: DateTime(2026, 11, 19),
    ),
  ];

  setUp(() {
    mockGetActiveProducts = MockGetActiveProducts();
    mockGetCategories = MockGetCategories();

    if (sl.isRegistered<ProductListCubit>()) {
      sl.unregister<ProductListCubit>();
    }
    if (sl.isRegistered<ProductFilterCubit>()) {
      sl.unregister<ProductFilterCubit>();
    }
    if (sl.isRegistered<GetCategories>()) {
      sl.unregister<GetCategories>();
    }
    if (sl.isRegistered<DateCalculationService>()) {
      sl.unregister<DateCalculationService>();
    }

    sl.registerLazySingleton<DateCalculationService>(
      () => const DateCalculationService(),
    );
    sl.registerLazySingleton<GetCategories>(() => mockGetCategories);
    sl.registerFactory(
      () => ProductListCubit(getActiveProducts: mockGetActiveProducts),
    );
    sl.registerFactory(
      () => ProductFilterCubit(dateCalculationService: sl()),
    );

    when(() => mockGetCategories()).thenAnswer((_) async => categories);
    when(() => mockGetActiveProducts.watch())
        .thenAnswer((_) => Stream.value(products));
  });

  tearDown(() {
    for (final unregister in [
      () => sl.isRegistered<ProductListCubit>()
          ? sl.unregister<ProductListCubit>()
          : null,
      () => sl.isRegistered<ProductFilterCubit>()
          ? sl.unregister<ProductFilterCubit>()
          : null,
      () => sl.isRegistered<GetCategories>()
          ? sl.unregister<GetCategories>()
          : null,
      () => sl.isRegistered<DateCalculationService>()
          ? sl.unregister<DateCalculationService>()
          : null,
    ]) {
      unregister();
    }
  });

  testWidgets('search filters products and shows empty state when no match',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: ProductsScreen(now: referenceNow)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Alpha Milk'), findsOneWidget);
    expect(find.text('Zeta Cleanser'), findsOneWidget);

    // Search for 'Alpha'
    await tester.enterText(
      find.byKey(const Key('products_search_field')),
      'Alpha',
    );
    await tester.pumpAndSettle();

    expect(find.text('Alpha Milk'), findsOneWidget);
    expect(find.text('Zeta Cleanser'), findsNothing);

    // Search for nonexistent product -> shows empty search state
    await tester.enterText(
      find.byKey(const Key('products_search_field')),
      'TidakAdaProdukIni',
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('products_no_matches_state')), findsOneWidget);
    expect(find.text('Tidak Ada Produk yang Cocok'), findsOneWidget);
  });

  testWidgets('filter chips (attention & category) and sort bottom sheet work accurately',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(home: ProductsScreen(now: referenceNow)),
    );
    await tester.pumpAndSettle();

    // Default newest order: Zeta Cleanser (Nov 19) before Alpha Milk (Nov 10)
    var cards = tester
        .widgetList<ProductListCard>(find.byType(ProductListCard))
        .toList();
    expect(cards.map((c) => c.product.name).toList(), [
      'Zeta Cleanser',
      'Alpha Milk',
    ]);

    // 1. Tap "Perlu Perhatian" chip -> only Alpha Milk (expiringSoon) remains
    await tester.tap(find.byKey(const Key('filter_attention_chip')));
    await tester.pumpAndSettle();

    expect(find.text('Alpha Milk'), findsOneWidget);
    expect(find.text('Zeta Cleanser'), findsNothing);

    // Toggle off "Perlu Perhatian"
    await tester.tap(find.byKey(const Key('filter_attention_chip')));
    await tester.pumpAndSettle();
    expect(find.text('Zeta Cleanser'), findsOneWidget);

    // 2. Open Filter & Sort bottom sheet, sort Nama (A-Z)
    await tester.tap(find.byKey(const Key('products_filter_sort_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('product_filter_bottom_sheet')), findsOneWidget);

    await tester.tap(find.byKey(const Key('sort_option_nameAsc')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filter_sheet_apply_button')));
    await tester.pumpAndSettle();

    cards = tester
        .widgetList<ProductListCard>(find.byType(ProductListCard))
        .toList();
    expect(cards.map((c) => c.product.name).toList(), [
      'Alpha Milk',
      'Zeta Cleanser',
    ]);

    // 3. Filter lifecycle status In Use via bottom sheet
    await tester.tap(find.byKey(const Key('products_filter_sort_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('lifecycle_filter_inUse')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filter_sheet_apply_button')));
    await tester.pumpAndSettle();

    expect(find.text('Zeta Cleanser'), findsOneWidget);
    expect(find.text('Alpha Milk'), findsNothing);
  });
}

