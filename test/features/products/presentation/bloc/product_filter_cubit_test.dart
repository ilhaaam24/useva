import 'package:flutter_test/flutter_test.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/features/products/domain/entities/product.dart';
import 'package:useva/features/products/presentation/bloc/product_filter_cubit.dart';

void main() {
  late ProductFilterCubit cubit;
  final referenceNow = DateTime(2026, 11, 20);

  final sampleProducts = [
    Product(
      id: 'p_alpha',
      name: 'Alpha Milk',
      brand: 'Greenfields',
      storageLocation: 'Kulkas',
      categoryId: 'cat_food_beverage',
      expiryDate: DateTime(2026, 11, 22), // expiringSoon (+2d)
      lifecycleStatus: LifecycleStatus.stored,
      createdAt: DateTime(2026, 11, 10),
      updatedAt: DateTime(2026, 11, 10),
    ),
    Product(
      id: 'p_zeta',
      name: 'Zeta Serum',
      brand: 'Skintific',
      storageLocation: 'Meja Rias',
      categoryId: 'cat_skincare_beauty',
      openedDate: DateTime(2026, 5, 19),
      paoValue: 6,
      paoUnit: PaoUnit.month, // paoEnded (19 Nov 2026)
      lifecycleStatus: LifecycleStatus.inUse,
      createdAt: DateTime(2026, 11, 18),
      updatedAt: DateTime(2026, 11, 18),
    ),
    Product(
      id: 'p_beta',
      name: 'Beta Soap',
      brand: 'Dove',
      storageLocation: 'Kamar Mandi',
      categoryId: 'cat_personal_care',
      expiryDate: DateTime(2027, 6, 1), // ok
      lifecycleStatus: LifecycleStatus.inUse,
      createdAt: DateTime(2026, 11, 15),
      updatedAt: DateTime(2026, 11, 15),
    ),
    Product(
      id: 'p_gamma',
      name: 'Gamma Sponge',
      categoryId: 'cat_household',
      lifecycleStatus: LifecycleStatus.stored, // undated
      createdAt: DateTime(2026, 11, 19),
      updatedAt: DateTime(2026, 11, 19),
    ),
  ];

  setUp(() {
    cubit = ProductFilterCubit();
  });

  tearDown(() async {
    await cubit.close();
  });

  test('filters by search query (name, brand, storageLocation)', () {
    cubit.setSearchQuery('skintific');
    expect(
      cubit.applyFiltersAndSort(sampleProducts, now: referenceNow).map((p) => p.id),
      ['p_zeta'],
    );

    cubit.setSearchQuery('kulkas');
    expect(
      cubit.applyFiltersAndSort(sampleProducts, now: referenceNow).map((p) => p.id),
      ['p_alpha'],
    );
  });

  test('filters by category and lifecycle status (stored, inUse, allActive)', () {
    cubit.setLifecycleFilter(ProductLifecycleFilter.inUse);
    expect(
      cubit.applyFiltersAndSort(sampleProducts, now: referenceNow).map((p) => p.id).toSet(),
      {'p_zeta', 'p_beta'},
    );

    cubit.setLifecycleFilter(ProductLifecycleFilter.stored);
    expect(
      cubit.applyFiltersAndSort(sampleProducts, now: referenceNow).map((p) => p.id).toSet(),
      {'p_alpha', 'p_gamma'},
    );

    cubit.selectCategory('cat_food_beverage');
    expect(
      cubit.applyFiltersAndSort(sampleProducts, now: referenceNow).map((p) => p.id),
      ['p_alpha'],
    );
  });

  test('filters by onlyNeedsAttention (expired / expiringSoon / paoEnded)', () {
    cubit.toggleNeedsAttention();
    final attention = cubit.applyFiltersAndSort(sampleProducts, now: referenceNow);
    expect(attention.map((p) => p.id).toSet(), {'p_alpha', 'p_zeta'});
  });

  test('sorts correctly: newest, nameAsc, nameDesc, relevantDateAsc', () {
    // Default newest
    expect(
      cubit.applyFiltersAndSort(sampleProducts, now: referenceNow).map((p) => p.id).toList(),
      ['p_gamma', 'p_zeta', 'p_beta', 'p_alpha'],
    );

    // Name A-Z
    cubit.setSortOption(ProductSortOption.nameAsc);
    expect(
      cubit.applyFiltersAndSort(sampleProducts, now: referenceNow).map((p) => p.id).toList(),
      ['p_alpha', 'p_beta', 'p_gamma', 'p_zeta'],
    );

    // Name Z-A
    cubit.setSortOption(ProductSortOption.nameDesc);
    expect(
      cubit.applyFiltersAndSort(sampleProducts, now: referenceNow).map((p) => p.id).toList(),
      ['p_zeta', 'p_gamma', 'p_beta', 'p_alpha'],
    );

    // Closest EXP/PAO date first, undated last
    cubit.setSortOption(ProductSortOption.relevantDateAsc);
    expect(
      cubit.applyFiltersAndSort(sampleProducts, now: referenceNow).map((p) => p.id).toList(),
      ['p_zeta', 'p_alpha', 'p_beta', 'p_gamma'],
    );
  });

  test('resetFilters restores default state', () {
    cubit.setSearchQuery('milk');
    cubit.selectCategory('cat_food_beverage');
    cubit.setLifecycleFilter(ProductLifecycleFilter.stored);
    cubit.setOnlyNeedsAttention(true);
    cubit.setSortOption(ProductSortOption.nameAsc);

    cubit.resetFilters();

    expect(cubit.state.searchQuery, '');
    expect(cubit.state.selectedCategoryId, isNull);
    expect(cubit.state.lifecycleFilter, ProductLifecycleFilter.allActive);
    expect(cubit.state.onlyNeedsAttention, isFalse);
    expect(cubit.state.sortOption, ProductSortOption.newest);
  });
}

