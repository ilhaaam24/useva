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

  testWidgets('displays category icon when imagePath is null or empty',
      (tester) async {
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
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('product_thumbnail_icon')), findsOneWidget);
    expect(find.byKey(const Key('product_thumbnail_image')), findsNothing);
    expect(find.text('Moisturizer'), findsOneWidget);
  });

  testWidgets('attempts to display Image.file when imagePath is present',
      (tester) async {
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
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('product_thumbnail_image')), findsOneWidget);
    expect(find.text('Sunscreen'), findsOneWidget);
  });
}

