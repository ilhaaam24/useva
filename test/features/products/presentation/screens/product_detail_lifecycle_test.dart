import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/core/di/injection_container.dart';
import 'package:useva/features/categories/domain/entities/category.dart';
import 'package:useva/features/categories/domain/usecases/get_categories.dart';
import 'package:useva/features/products/domain/entities/product.dart';
import 'package:useva/features/products/domain/usecases/delete_product.dart';
import 'package:useva/features/products/domain/usecases/get_product_by_id.dart';
import 'package:useva/features/products/domain/usecases/mark_product_as_consumed.dart';
import 'package:useva/features/products/domain/usecases/mark_product_as_discarded.dart';
import 'package:useva/features/products/domain/usecases/mark_product_as_opened.dart';
import 'package:useva/features/products/presentation/bloc/product_detail_cubit.dart';
import 'package:useva/features/products/presentation/screens/product_detail_screen.dart';

class MockGetProductById extends Mock implements GetProductById {}
class MockGetCategories extends Mock implements GetCategories {}
class MockDeleteProduct extends Mock implements DeleteProduct {}
class MockMarkProductAsOpened extends Mock implements MarkProductAsOpened {}
class MockMarkProductAsConsumed extends Mock implements MarkProductAsConsumed {}
class MockMarkProductAsDiscarded extends Mock implements MarkProductAsDiscarded {}

void main() {
  late MockGetProductById mockGetProductById;
  late MockGetCategories mockGetCategories;
  late MockDeleteProduct mockDeleteProduct;
  late MockMarkProductAsOpened mockMarkProductAsOpened;
  late MockMarkProductAsConsumed mockMarkProductAsConsumed;
  late MockMarkProductAsDiscarded mockMarkProductAsDiscarded;

  final referenceNow = DateTime(2026, 11, 20);
  final skincareCategory = Category(
    id: 'cat_skincare_beauty',
    name: 'Skincare & Beauty',
    icon: 'spa',
    isDefault: true,
    createdAt: DateTime(2025, 1, 1),
  );

  setUpAll(() {
    registerFallbackValue(
      Product(
        id: 'fallback',
        name: 'Fallback',
        categoryId: 'cat_skincare_beauty',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
    );
  });

  setUp(() {
    mockGetProductById = MockGetProductById();
    mockGetCategories = MockGetCategories();
    mockDeleteProduct = MockDeleteProduct();
    mockMarkProductAsOpened = MockMarkProductAsOpened();
    mockMarkProductAsConsumed = MockMarkProductAsConsumed();
    mockMarkProductAsDiscarded = MockMarkProductAsDiscarded();

    if (sl.isRegistered<ProductDetailCubit>()) {
      sl.unregister<ProductDetailCubit>();
    }
    sl.registerFactory(
      () => ProductDetailCubit(
        getProductById: mockGetProductById,
        getCategories: mockGetCategories,
        deleteProduct: mockDeleteProduct,
        markProductAsOpened: mockMarkProductAsOpened,
        markProductAsConsumed: mockMarkProductAsConsumed,
        markProductAsDiscarded: mockMarkProductAsDiscarded,
      ),
    );
  });

  tearDown(() {
    if (sl.isRegistered<ProductDetailCubit>()) {
      sl.unregister<ProductDetailCubit>();
    }
  });

  group('PAO info dialog (Task 9.5)', () {
    testWidgets('opens "Apa itu PAO?" dialog and dismisses on Mengerti',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final product = Product(
        id: 'p_pao_info',
        name: 'Toner Glow',
        categoryId: 'cat_skincare_beauty',
        paoValue: 6,
        paoUnit: PaoUnit.month,
        lifecycleStatus: LifecycleStatus.stored,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );

      when(() => mockGetProductById.watch('p_pao_info'))
          .thenAnswer((_) => Stream.value(product));
      when(() => mockGetCategories())
          .thenAnswer((_) async => [skincareCategory]);

      await tester.pumpWidget(
        MaterialApp(
          home: ProductDetailScreen(
            productId: 'p_pao_info',
            now: referenceNow,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('pao_info_button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('pao_info_button')));
      await tester.pumpAndSettle();

      expect(find.text('Apa itu PAO?'), findsWidgets);
      expect(
        find.textContaining('PAO (Period After Opening) adalah masa ketahanan produk'),
        findsOneWidget,
      );

      await tester.tap(find.text('Mengerti'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('PAO (Period After Opening) adalah masa ketahanan produk'),
        findsNothing,
      );
    });
  });

  group('Date edge cases on ProductDetailScreen (Task 9.6)', () {
    testWidgets('handles product with NO dates at all cleanly', (tester) async {
      final product = Product(
        id: 'p_nodates',
        name: 'Spons Cuci Piring',
        categoryId: 'cat_household',
        lifecycleStatus: LifecycleStatus.stored,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );

      when(() => mockGetProductById.watch('p_nodates'))
          .thenAnswer((_) => Stream.value(product));
      when(() => mockGetCategories())
          .thenAnswer((_) async => [skincareCategory]);

      await tester.pumpWidget(
        MaterialApp(
          home: ProductDetailScreen(
            productId: 'p_nodates',
            now: referenceNow,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('product_detail_status_banner')), findsNothing);
      expect(find.text('Tidak dicatat'), findsOneWidget);
      expect(find.text('Tidak ada batas PAO'), findsOneWidget);
      expect(find.text('Belum dibuka'), findsOneWidget);
      expect(
        find.byKey(const Key('product_detail_pao_pending_hint')),
        findsNothing,
      );
    });

    testWidgets('handles product with ONLY EXP date', (tester) async {
      final product = Product(
        id: 'p_exp_only',
        name: 'Oat Milk',
        categoryId: 'cat_food_beverage',
        expiryDate: DateTime(2026, 11, 24),
        lifecycleStatus: LifecycleStatus.stored,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );

      when(() => mockGetProductById.watch('p_exp_only'))
          .thenAnswer((_) => Stream.value(product));
      when(() => mockGetCategories())
          .thenAnswer((_) async => [skincareCategory]);

      await tester.pumpWidget(
        MaterialApp(
          home: ProductDetailScreen(
            productId: 'p_exp_only',
            now: referenceNow,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('product_detail_status_banner')), findsOneWidget);
      expect(find.text('EXP dalam 4 hari'), findsOneWidget);
      expect(find.text('Tidak ada batas PAO'), findsOneWidget);
    });

    testWidgets('handles product with ONLY PAO (unopened shows pending hint)',
        (tester) async {
      final product = Product(
        id: 'p_pao_only_unopened',
        name: 'Facial Wash',
        categoryId: 'cat_skincare_beauty',
        paoValue: 12,
        paoUnit: PaoUnit.month,
        lifecycleStatus: LifecycleStatus.stored,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );

      when(() => mockGetProductById.watch('p_pao_only_unopened'))
          .thenAnswer((_) => Stream.value(product));
      when(() => mockGetCategories())
          .thenAnswer((_) async => [skincareCategory]);

      await tester.pumpWidget(
        MaterialApp(
          home: ProductDetailScreen(
            productId: 'p_pao_only_unopened',
            now: referenceNow,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('product_detail_status_banner')), findsNothing);
      expect(find.byKey(const Key('product_detail_pao_end_date')), findsNothing);
      expect(
        find.byKey(const Key('product_detail_pao_pending_hint')),
        findsOneWidget,
      );
      expect(find.text('Tidak dicatat'), findsOneWidget);
    });

    testWidgets(
        'handles product with BOTH EXP and PAO by picking whichever ends earlier',
        (tester) async {
      final product = Product(
        id: 'p_both_dates',
        name: 'Sunscreen SPF50',
        categoryId: 'cat_skincare_beauty',
        expiryDate: DateTime(2026, 11, 25), // +5 days (earlier than PAO)
        openedDate: DateTime(2026, 11, 1),
        paoValue: 6,
        paoUnit: PaoUnit.month, // ends 1 May 2027
        lifecycleStatus: LifecycleStatus.inUse,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );

      when(() => mockGetProductById.watch('p_both_dates'))
          .thenAnswer((_) => Stream.value(product));
      when(() => mockGetCategories())
          .thenAnswer((_) async => [skincareCategory]);

      await tester.pumpWidget(
        MaterialApp(
          home: ProductDetailScreen(
            productId: 'p_both_dates',
            now: referenceNow,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('product_detail_status_banner')), findsOneWidget);
      expect(find.text('EXP dalam 5 hari'), findsOneWidget);
      expect(find.byKey(const Key('product_detail_pao_end_date')), findsOneWidget);
    });
  });

  group('Consumed & Discarded confirmation dialogs (Task 9.11)', () {
    final activeProduct = Product(
      id: 'p_confirm_1',
      name: 'Serum Hyaluronic',
      categoryId: 'cat_skincare_beauty',
      lifecycleStatus: LifecycleStatus.inUse,
      openedDate: DateTime(2026, 10, 1),
      createdAt: DateTime(2026, 9, 1),
      updatedAt: DateTime(2026, 10, 1),
    );

    testWidgets(
        'Consumed confirmation: cancel does not trigger usecase, confirm calls markProductAsConsumed',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      when(() => mockGetProductById.watch('p_confirm_1'))
          .thenAnswer((_) => Stream.value(activeProduct));
      when(() => mockGetCategories())
          .thenAnswer((_) async => [skincareCategory]);
      when(() => mockMarkProductAsConsumed(any(), note: any(named: 'note')))
          .thenAnswer(
        (_) async => activeProduct.copyWith(
          lifecycleStatus: LifecycleStatus.consumed,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ProductDetailScreen(
            productId: 'p_confirm_1',
            now: referenceNow,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open dialog and cancel
      await tester.tap(find.byKey(const Key('mark_as_consumed_button')));
      await tester.pumpAndSettle();
      expect(find.text('Tandai Produk Habis'), findsOneWidget);

      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      verifyNever(
        () => mockMarkProductAsConsumed(any(), note: any(named: 'note')),
      );

      // Open dialog and confirm
      await tester.tap(find.byKey(const Key('mark_as_consumed_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tandai Habis').last);
      await tester.pumpAndSettle();

      verify(
        () => mockMarkProductAsConsumed(activeProduct, note: any(named: 'note')),
      ).called(1);
    });

    testWidgets(
        'Discarded confirmation: cancel does not trigger usecase, confirm calls markProductAsDiscarded',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      when(() => mockGetProductById.watch('p_confirm_1'))
          .thenAnswer((_) => Stream.value(activeProduct));
      when(() => mockGetCategories())
          .thenAnswer((_) async => [skincareCategory]);
      when(() => mockMarkProductAsDiscarded(any(), note: any(named: 'note')))
          .thenAnswer(
        (_) async => activeProduct.copyWith(
          lifecycleStatus: LifecycleStatus.discarded,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ProductDetailScreen(
            productId: 'p_confirm_1',
            now: referenceNow,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open dialog and cancel
      await tester.tap(find.byKey(const Key('mark_as_discarded_button')));
      await tester.pumpAndSettle();
      expect(find.text('Tandai Produk Dibuang'), findsOneWidget);

      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      verifyNever(
        () => mockMarkProductAsDiscarded(any(), note: any(named: 'note')),
      );

      // Open dialog and confirm
      await tester.tap(find.byKey(const Key('mark_as_discarded_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buang Produk').last);
      await tester.pumpAndSettle();

      verify(
        () => mockMarkProductAsDiscarded(activeProduct, note: any(named: 'note')),
      ).called(1);
    });
  });
}

