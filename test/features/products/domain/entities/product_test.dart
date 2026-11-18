import 'package:flutter_test/flutter_test.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/features/products/domain/entities/product.dart';

void main() {
  final now = DateTime(2026, 11, 18);
  final product = Product(
    id: 'prod_1',
    name: 'Moisturizer',
    brand: 'Cerave',
    categoryId: 'cat_skincare_beauty',
    paoValue: 12,
    paoUnit: PaoUnit.month,
    lifecycleStatus: LifecycleStatus.stored,
    createdAt: now,
    updatedAt: now,
  );

  test('Product entity equality with Equatable', () {
    final sameProduct = Product(
      id: 'prod_1',
      name: 'Moisturizer',
      brand: 'Cerave',
      categoryId: 'cat_skincare_beauty',
      paoValue: 12,
      paoUnit: PaoUnit.month,
      lifecycleStatus: LifecycleStatus.stored,
      createdAt: now,
      updatedAt: now,
    );

    expect(product, equals(sameProduct));
  });

  test('Product copyWith updates fields correctly', () {
    final updated = product.copyWith(
      lifecycleStatus: LifecycleStatus.inUse,
      openedDate: now,
    );

    expect(updated.lifecycleStatus, equals(LifecycleStatus.inUse));
    expect(updated.openedDate, equals(now));
    expect(updated.name, equals('Moisturizer'));
    expect(updated.isInUse, isTrue);
    expect(updated.isActive, isTrue);
  });
}

