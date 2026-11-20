import 'package:equatable/equatable.dart';
import '../../../../core/constants/enums.dart';

class ProductFilterState extends Equatable {
  final String searchQuery;
  final String? selectedCategoryId;
  final ProductLifecycleFilter lifecycleFilter;
  final bool onlyNeedsAttention;
  final ProductSortOption sortOption;

  const ProductFilterState({
    this.searchQuery = '',
    this.selectedCategoryId,
    this.lifecycleFilter = ProductLifecycleFilter.allActive,
    this.onlyNeedsAttention = false,
    this.sortOption = ProductSortOption.newest,
  });

  bool get hasAnyFilter =>
      searchQuery.trim().isNotEmpty ||
      selectedCategoryId != null ||
      lifecycleFilter != ProductLifecycleFilter.allActive ||
      onlyNeedsAttention;

  int get activeSheetFilterCount {
    int count = 0;
    if (lifecycleFilter != ProductLifecycleFilter.allActive) count++;
    if (onlyNeedsAttention) count++;
    if (sortOption != ProductSortOption.newest) count++;
    return count;
  }

  ProductFilterState copyWith({
    String? searchQuery,
    String? selectedCategoryId,
    bool clearCategory = false,
    ProductLifecycleFilter? lifecycleFilter,
    bool? onlyNeedsAttention,
    ProductSortOption? sortOption,
  }) {
    return ProductFilterState(
      searchQuery: searchQuery ?? this.searchQuery,
      selectedCategoryId:
          clearCategory ? null : (selectedCategoryId ?? this.selectedCategoryId),
      lifecycleFilter: lifecycleFilter ?? this.lifecycleFilter,
      onlyNeedsAttention: onlyNeedsAttention ?? this.onlyNeedsAttention,
      sortOption: sortOption ?? this.sortOption,
    );
  }

  @override
  List<Object?> get props => [
        searchQuery,
        selectedCategoryId,
        lifecycleFilter,
        onlyNeedsAttention,
        sortOption,
      ];
}

