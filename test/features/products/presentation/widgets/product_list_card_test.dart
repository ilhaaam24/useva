import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/features/categories/domain/entities/category.dart';
import 'package:useva/features/products/domain/entities/product.dart';
import 'package:useva/features/products/presentation/widgets/product_list_card.dart';

void main() {
  final testCategory = Category(
    id: 'cat_skincare_beauty',
    name: 'Skincare & Beauty',
    icon: 'spa',
    isDefault: true,
    createdAt: DateTime(2025, 1, 1),
  );

  final referenceNow = DateTime(2026, 11, 20);

  testWidgets('displays category icon when imagePath is null or empty', (
    tester,
  ) async {
    final productWithoutImage = Product(
      id: 'p1',
      name: 'Moisturizer',
      categoryId: 'cat_skincare_beauty',
      lifecycleStatus: LifecycleStatus.stored,
      createdAt: DateTime(2025, 1, 1),
      updatedAt: DateTime(2025, 1, 1),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProductListCard(
            product: productWithoutImage,
            category: testCategory,
            now: referenceNow,
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('product_thumbnail_icon')), findsOneWidget);
    expect(find.byKey(const Key('product_thumbnail_image')), findsNothing);
    expect(find.byKey(const Key('product_date_status_badge')), findsNothing);
    expect(find.text('Moisturizer'), findsOneWidget);
  });

  testWidgets('attempts to display Image.file when imagePath is present', (
    tester,
  ) async {
    final productWithImage = Product(
      id: 'p2',
      name: 'Sunscreen',
      categoryId: 'cat_skincare_beauty',
      imagePath: '/path/to/mock/image.jpg',
      lifecycleStatus: LifecycleStatus.stored,
      createdAt: DateTime(2025, 1, 1),
      updatedAt: DateTime(2025, 1, 1),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProductListCard(
            product: productWithImage,
            category: testCategory,
            now: referenceNow,
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('product_thumbnail_image')), findsOneWidget);
    expect(find.text('Sunscreen'), findsOneWidget);
  });

  testWidgets('displays Expired status badge when expiryDate has passed', (
    tester,
  ) async {
    final expiredProduct = Product(
      id: 'p3',
      name: 'Expired Milk',
      categoryId: 'cat_food_beverage',
      expiryDate: DateTime(2026, 11, 15),
      lifecycleStatus: LifecycleStatus.stored,
      createdAt: DateTime(2025, 1, 1),
      updatedAt: DateTime(2025, 1, 1),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProductListCard(
            product: expiredProduct,
            category: testCategory,
            now: referenceNow,
            onTap: () {},
          ),
        ),
      ),
    );

    final badgeFinder = find.byKey(const Key('product_date_status_badge'));
    expect(badgeFinder, findsOneWidget);
    expect(
      find.descendant(
        of: badgeFinder,
        matching: find.textContaining('Expired'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('displays Expiring Soon badge when expiryDate is within 7 days', (
    tester,
  ) async {
    final soonProduct = Product(
      id: 'p4',
      name: 'Yogurt',
      categoryId: 'cat_food_beverage',
      expiryDate: DateTime(2026, 11, 23),
      lifecycleStatus: LifecycleStatus.stored,
      createdAt: DateTime(2025, 1, 1),
      updatedAt: DateTime(2025, 1, 1),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProductListCard(
            product: soonProduct,
            category: testCategory,
            now: referenceNow,
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('product_date_status_badge')), findsOneWidget);
    expect(find.textContaining('Expiring Soon'), findsOneWidget);
    expect(find.textContaining('EXP in 3 days'), findsOneWidget);
  });

  testWidgets('displays PAO Ending badge when PAO end date is within 7 days', (
    tester,
  ) async {
    final paoSoonProduct = Product(
      id: 'p5',
      name: 'Retinol Serum',
      categoryId: 'cat_skincare_beauty',
      openedDate: DateTime(2026, 5, 24),
      paoValue: 6,
      paoUnit: PaoUnit.month, // ends 24 Nov 2026 -> 4 days from 20 Nov
      lifecycleStatus: LifecycleStatus.inUse,
      createdAt: DateTime(2025, 1, 1),
      updatedAt: DateTime(2025, 1, 1),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProductListCard(
            product: paoSoonProduct,
            category: testCategory,
            now: referenceNow,
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('product_date_status_badge')), findsOneWidget);
    expect(find.textContaining('PAO Ending'), findsOneWidget);
    expect(find.textContaining('PAO ends in 4 days'), findsOneWidget);
  });
}
