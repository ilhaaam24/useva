import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/core/di/injection_container.dart';
import 'package:useva/features/categories/domain/entities/category.dart';
import 'package:useva/features/categories/domain/usecases/get_categories.dart';
import 'package:useva/features/history/domain/usecases/get_history_products.dart';
import 'package:useva/features/history/presentation/bloc/history_cubit.dart';
import 'package:useva/features/history/presentation/screens/history_screen.dart';
import 'package:useva/features/products/domain/entities/product.dart';

class MockGetHistoryProducts extends Mock implements GetHistoryProducts {}
class MockGetCategories extends Mock implements GetCategories {}

void main() {
  late MockGetHistoryProducts mockGetHistoryProducts;
  late MockGetCategories mockGetCategories;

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
    mockGetHistoryProducts = MockGetHistoryProducts();
    mockGetCategories = MockGetCategories();

    if (sl.isRegistered<HistoryCubit>()) {
      sl.unregister<HistoryCubit>();
    }
    sl.registerFactory(
      () => HistoryCubit(
        getHistoryProducts: mockGetHistoryProducts,
        getCategories: mockGetCategories,
      ),
    );
  });

  tearDown(() {
    if (sl.isRegistered<HistoryCubit>()) {
      sl.unregister<HistoryCubit>();
    }
  });

  testWidgets('renders empty state when no consumed/discarded products exist',
      (tester) async {
    when(() => mockGetCategories()).thenAnswer((_) async => categories);
    when(() => mockGetHistoryProducts.watch())
        .thenAnswer((_) => Stream.value([]));

    await tester.pumpWidget(const MaterialApp(home: HistoryScreen()));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('history_empty_state')), findsOneWidget);
    expect(find.text('Belum Ada Riwayat Produk'), findsOneWidget);
  });

  testWidgets('renders consumed and discarded products and filters by segment',
      (tester) async {
    final historyItems = [
      Product(
        id: 'p_consumed',
        name: 'Facial Wash',
        categoryId: 'cat_skincare_beauty',
        lifecycleStatus: LifecycleStatus.consumed,
        consumedAt: DateTime(2026, 11, 18),
        createdAt: DateTime(2026, 10, 1),
        updatedAt: DateTime(2026, 11, 18),
      ),
      Product(
        id: 'p_discarded',
        name: 'Susu Basi',
        categoryId: 'cat_food_beverage',
        lifecycleStatus: LifecycleStatus.discarded,
        discardedAt: DateTime(2026, 11, 19),
        createdAt: DateTime(2026, 11, 1),
        updatedAt: DateTime(2026, 11, 19),
      ),
    ];

    when(() => mockGetCategories()).thenAnswer((_) async => categories);
    when(() => mockGetHistoryProducts.watch())
        .thenAnswer((_) => Stream.value(historyItems));

    await tester.pumpWidget(const MaterialApp(home: HistoryScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Facial Wash'), findsOneWidget);
    expect(find.text('Susu Basi'), findsOneWidget);
    expect(find.text('Consumed'), findsOneWidget);
    expect(find.text('Discarded'), findsOneWidget);

    // Tap Consumed filter segment
    await tester.tap(find.text('Consumed (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Facial Wash'), findsOneWidget);
    expect(find.text('Susu Basi'), findsNothing);

    // Tap Discarded filter segment
    await tester.tap(find.text('Discarded (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Facial Wash'), findsNothing);
    expect(find.text('Susu Basi'), findsOneWidget);
  });
}

