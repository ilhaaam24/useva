import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/enums.dart';
import '../../domain/entities/product.dart';
import '../../domain/services/date_calculation_service.dart';
import 'product_filter_state.dart';

class ProductFilterCubit extends Cubit<ProductFilterState> {
  final DateCalculationService dateCalculationService;

  ProductFilterCubit({
    this.dateCalculationService = const DateCalculationService(),
  }) : super(const ProductFilterState());

  void setSearchQuery(String query) {
    emit(state.copyWith(searchQuery: query));
  }

  void selectCategory(String? categoryId) {
    if (categoryId == null) {
      emit(state.copyWith(clearCategory: true));
    } else {
      emit(state.copyWith(selectedCategoryId: categoryId));
    }
  }

  void setLifecycleFilter(ProductLifecycleFilter filter) {
    emit(state.copyWith(lifecycleFilter: filter));
  }

  void setOnlyNeedsAttention(bool value) {
    emit(state.copyWith(onlyNeedsAttention: value));
  }

  void toggleNeedsAttention() {
    emit(state.copyWith(onlyNeedsAttention: !state.onlyNeedsAttention));
  }

  void setSortOption(ProductSortOption option) {
    emit(state.copyWith(sortOption: option));
  }

  void applySheetOptions({
    required ProductLifecycleFilter lifecycleFilter,
    required bool onlyNeedsAttention,
    required ProductSortOption sortOption,
  }) {
    emit(
      state.copyWith(
        lifecycleFilter: lifecycleFilter,
        onlyNeedsAttention: onlyNeedsAttention,
        sortOption: sortOption,
      ),
    );
  }

  void resetFilters() {
    emit(const ProductFilterState());
  }

  /// Applies current search, category, lifecycle, attention filters and sort option.
  List<Product> applyFiltersAndSort(
    List<Product> products, {
    DateTime? now,
  }) {
    final query = state.searchQuery.trim().toLowerCase();

    final filtered = products.where((product) {
      if (state.selectedCategoryId != null &&
          product.categoryId != state.selectedCategoryId) {
        return false;
      }

      if (state.lifecycleFilter == ProductLifecycleFilter.stored &&
          product.lifecycleStatus != LifecycleStatus.stored) {
        return false;
      }
      if (state.lifecycleFilter == ProductLifecycleFilter.inUse &&
          product.lifecycleStatus != LifecycleStatus.inUse) {
        return false;
      }

      if (state.onlyNeedsAttention) {
        final status = dateCalculationService.getDateStatus(product, now: now);
        if (!status.needsAttention) {
          return false;
        }
      }

      if (query.isNotEmpty) {
        final nameMatch = product.name.toLowerCase().contains(query);
        final brandMatch = product.brand != null &&
            product.brand!.toLowerCase().contains(query);
        final locMatch = product.storageLocation != null &&
            product.storageLocation!.toLowerCase().contains(query);
        if (!nameMatch && !brandMatch && !locMatch) {
          return false;
        }
      }

      return true;
    }).toList();

    switch (state.sortOption) {
      case ProductSortOption.newest:
        filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case ProductSortOption.nameAsc:
        filtered.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
      case ProductSortOption.nameDesc:
        filtered.sort(
          (a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()),
        );
      case ProductSortOption.relevantDateAsc:
        filtered.sort((a, b) {
          final dateA = dateCalculationService.getRelevantDate(a);
          final dateB = dateCalculationService.getRelevantDate(b);
          if (dateA == null && dateB == null) {
            return b.createdAt.compareTo(a.createdAt);
          }
          if (dateA == null) return 1;
          if (dateB == null) return -1;
          final dateCmp = dateA.compareTo(dateB);
          if (dateCmp != 0) return dateCmp;
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        });
    }

    return filtered;
  }
}

