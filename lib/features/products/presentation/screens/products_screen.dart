import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/platform_adaptive.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../categories/domain/usecases/get_categories.dart';
import '../../../templates/presentation/bloc/template_list_cubit.dart';
import '../../../templates/presentation/widgets/template_list_sheet.dart';
import '../../domain/services/date_calculation_service.dart';
import '../bloc/product_filter_cubit.dart';
import '../bloc/product_filter_state.dart';
import '../bloc/product_list_cubit.dart';
import '../bloc/product_list_state.dart';
import '../widgets/product_filter_sheet.dart';
import '../widgets/product_list_card.dart';

class ProductsScreen extends StatefulWidget {
  final DateTime? now;

  const ProductsScreen({super.key, this.now});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  Map<String, Category> _categoriesMap = {};
  List<Category> _categoriesList = [];
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final getCategories = sl<GetCategories>();
      final list = await getCategories();
      if (mounted) {
        setState(() {
          _categoriesList = list;
          _categoriesMap = {for (final cat in list) cat.id: cat};
        });
      }
    } catch (_) {}
  }

  Future<void> _openFilterSheet(
    BuildContext context,
    ProductFilterState currentFilter,
  ) async {
    final result = await showProductFilterSheet(
      context: context,
      initialState: currentFilter,
    );
    if (result != null && context.mounted) {
      context.read<ProductFilterCubit>().applySheetOptions(
            lifecycleFilter: result.lifecycleFilter,
            onlyNeedsAttention: result.onlyNeedsAttention,
            sortOption: result.sortOption,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isApple = PlatformAdaptive.isIOS(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dateService = sl.isRegistered<DateCalculationService>()
        ? sl<DateCalculationService>()
        : const DateCalculationService();

    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => sl<ProductListCubit>()..loadActiveProducts(),
        ),
        BlocProvider(
          create: (_) => sl.isRegistered<ProductFilterCubit>()
              ? sl<ProductFilterCubit>()
              : ProductFilterCubit(dateCalculationService: dateService),
        ),
      ],
      child: Scaffold(
        appBar: AppBar(
          centerTitle: isApple,
          title: const Text('My Products'),
          actions: [
            IconButton(
              key: const Key('products_calendar_button'),
              tooltip: 'Kalender EXP & PAO',
              onPressed: () => context.push(AppRouter.calendar),
              icon: Icon(
                isApple
                    ? CupertinoIcons.calendar
                    : Icons.calendar_month_outlined,
                size: 21,
              ),
            ),
            if (sl.isRegistered<TemplateListCubit>())
              IconButton(
                key: const Key('products_templates_button'),
                tooltip: 'Template Produk',
                onPressed: () async {
                  final selected =
                      await showTemplateListSheet(context: context);
                  if (selected != null && context.mounted) {
                    await context.push(AppRouter.addProduct, extra: selected);
                  }
                },
                icon: Icon(
                  isApple ? CupertinoIcons.bookmark : Icons.bookmarks_outlined,
                  size: 21,
                ),
              ),
            if (isApple)
              CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                onPressed: () async {
                  await context.push(AppRouter.addProduct);
                },
                child: const Icon(CupertinoIcons.plus, size: 22),
              ),
          ],
        ),
        floatingActionButton: isApple
            ? null
            : FloatingActionButton.extended(
                heroTag: 'products_add_fab',
                onPressed: () async {
                  await context.push(AppRouter.addProduct);
                },
                icon: const Icon(Icons.add),
                label: const Text('Tambah Produk'),
              ),
        body: BlocBuilder<ProductListCubit, ProductListState>(
          builder: (context, listState) {
            if (listState is ProductListLoading) {
              return const Center(child: CircularProgressIndicator.adaptive());
            }

            if (listState is ProductListError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        isApple
                            ? CupertinoIcons.exclamationmark_triangle
                            : Icons.error_outline,
                        size: 44,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Gagal memuat produk',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        listState.message,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: isDark
                              ? AppColors.mutedTextDark
                              : AppColors.mutedTextLight,
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: () {
                          context.read<ProductListCubit>().loadActiveProducts();
                        },
                        icon: Icon(
                          isApple ? CupertinoIcons.refresh : Icons.refresh,
                        ),
                        label: const Text('Muat Ulang'),
                      ),
                    ],
                  ),
                ),
              );
            }

            if (listState is ProductListEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.subtleDark
                              : AppColors.subtleLight,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isDark
                                ? AppColors.borderDark
                                : AppColors.borderLight,
                            width: 1,
                          ),
                        ),
                        child: Icon(
                          isApple
                              ? CupertinoIcons.archivebox
                              : Icons.inventory_2_outlined,
                          size: 50,
                          color: isDark
                              ? AppColors.lightBlue
                              : AppColors.primaryBlue,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Belum Ada Produk',
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Mulai catat produk makanan, skincare, atau kebutuhan rumah tangga untuk memantau tanggal EXP dan PAO.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: isDark
                              ? AppColors.mutedTextDark
                              : AppColors.mutedTextLight,
                        ),
                      ),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: () async {
                          await context.push(AppRouter.addProduct);
                        },
                        icon: Icon(isApple ? CupertinoIcons.plus : Icons.add),
                        label: const Text('Tambah Produk Pertama'),
                      ),
                    ],
                  ),
                ),
              );
            }

            if (listState is ProductListLoaded) {
              return BlocBuilder<ProductFilterCubit, ProductFilterState>(
                builder: (context, filterState) {
                  final filterCubit = context.read<ProductFilterCubit>();
                  final filteredProducts = filterCubit.applyFiltersAndSort(
                    listState.products,
                    now: widget.now,
                  );

                  return Column(
                    children: [
                      // Search Bar + Filter/Sort Button (Tasks 8.1 & 8.8)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: isApple
                                  ? CupertinoSearchTextField(
                                      key: const Key('products_search_field'),
                                      controller: _searchController,
                                      placeholder:
                                          'Cari nama, brand, lokasi...',
                                      style: TextStyle(
                                        color: isDark
                                            ? AppColors.offWhite
                                            : AppColors.darkCharcoal,
                                      ),
                                      onChanged: filterCubit.setSearchQuery,
                                    )
                                  : TextField(
                                      key: const Key('products_search_field'),
                                      controller: _searchController,
                                      decoration: InputDecoration(
                                        hintText: 'Cari nama, brand, lokasi...',
                                        prefixIcon:
                                            const Icon(Icons.search, size: 20),
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 10,
                                        ),
                                        suffixIcon:
                                            filterState.searchQuery.isNotEmpty
                                                ? IconButton(
                                                    icon: const Icon(
                                                      Icons.clear,
                                                      size: 18,
                                                    ),
                                                    onPressed: () {
                                                      _searchController.clear();
                                                      filterCubit
                                                          .setSearchQuery('');
                                                    },
                                                  )
                                                : null,
                                      ),
                                      onChanged: filterCubit.setSearchQuery,
                                    ),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              key: const Key('products_filter_sort_button'),
                              borderRadius: BorderRadius.circular(10),
                              onTap: () =>
                                  _openFilterSheet(context, filterState),
                              child: Container(
                                height: isApple ? 36 : 46,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  color: filterState.activeSheetFilterCount > 0
                                      ? (isDark
                                          ? AppColors.primaryBlue
                                          : AppColors.darkCharcoal)
                                      : (isDark
                                          ? AppColors.surfaceDark
                                          : AppColors.surfaceLight),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color:
                                        filterState.activeSheetFilterCount > 0
                                            ? (isDark
                                                ? AppColors.primaryBlue
                                                : AppColors.darkCharcoal)
                                            : (isDark
                                                ? AppColors.borderDark
                                                : AppColors.borderLight),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      isApple
                                          ? CupertinoIcons.slider_horizontal_3
                                          : Icons.tune_outlined,
                                      size: 18,
                                      color:
                                          filterState.activeSheetFilterCount > 0
                                              ? Colors.white
                                              : (isDark
                                                  ? AppColors.offWhite
                                                  : AppColors.darkCharcoal),
                                    ),
                                    if (filterState.activeSheetFilterCount >
                                        0) ...[
                                      const SizedBox(width: 5),
                                      Text(
                                        '${filterState.activeSheetFilterCount}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Filter Chips Row: Attention quick toggle + Categories (Tasks 8.3 & 8.5)
                      SizedBox(
                        height: 44,
                        child: ListView(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          scrollDirection: Axis.horizontal,
                          children: [
                            // Quick "Perlu Perhatian" filter chip (Task 8.5)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                key: const Key('filter_attention_chip'),
                                label: const Text('Perlu Perhatian'),
                                selected: filterState.onlyNeedsAttention,
                                showCheckmark: false,
                                backgroundColor: isDark
                                    ? AppColors.surfaceDark
                                    : AppColors.surfaceLight,
                                selectedColor: isDark
                                    ? const Color(0xFF2D1A1E)
                                    : const Color(0xFFFEF2F2),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  side: BorderSide(
                                    color: filterState.onlyNeedsAttention
                                        ? (isDark
                                            ? const Color(0xFF991B1B)
                                            : const Color(0xFFFCA5A5))
                                        : (isDark
                                            ? AppColors.borderDark
                                            : AppColors.borderLight),
                                    width: 1,
                                  ),
                                ),
                                labelStyle: TextStyle(
                                  fontSize: 13,
                                  fontWeight: filterState.onlyNeedsAttention
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: filterState.onlyNeedsAttention
                                      ? (isDark
                                          ? const Color(0xFFFCA5A5)
                                          : const Color(0xFFB91C1C))
                                      : (isDark
                                          ? AppColors.offWhite
                                          : const Color(0xFF4B5563)),
                                ),
                                onSelected: (_) =>
                                    filterCubit.toggleNeedsAttention(),
                              ),
                            ),

                            // "Semua" Category Chip
                            if (_categoriesList.isNotEmpty) ...[
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: _buildCategoryChip(
                                  label: 'Semua',
                                  isSelected:
                                      filterState.selectedCategoryId == null,
                                  isDark: isDark,
                                  onSelected: () =>
                                      filterCubit.selectCategory(null),
                                ),
                              ),
                              ..._categoriesList.map((category) {
                                final isSelected =
                                    filterState.selectedCategoryId ==
                                        category.id;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: _buildCategoryChip(
                                    label: category.name,
                                    isSelected: isSelected,
                                    isDark: isDark,
                                    onSelected: () => filterCubit
                                        .selectCategory(
                                            isSelected ? null : category.id),
                                  ),
                                );
                              }),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 4),

                      // Product Count, Active Sort & Reset Indicator
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '${filteredProducts.length} Produk · ${filterState.sortOption.displayName}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: isDark
                                      ? AppColors.mutedTextDark
                                      : AppColors.mutedTextLight,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (filterState.hasAnyFilter ||
                                filterState.sortOption !=
                                    ProductSortOption.newest)
                              GestureDetector(
                                key: const Key('products_reset_filter_button'),
                                onTap: () {
                                  _searchController.clear();
                                  filterCubit.resetFilters();
                                },
                                child: const Text(
                                  'Reset Filter',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primaryBlue,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 4),

                      // Products List or No Matches Empty State (Task 8.9)
                      Expanded(
                        child: filteredProducts.isEmpty
                            ? Center(
                                key: const Key('products_no_matches_state'),
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        isApple
                                            ? CupertinoIcons.search
                                            : Icons.search_off_outlined,
                                        size: 40,
                                        color: isDark
                                            ? AppColors.mutedTextDark
                                            : AppColors.mutedTextLight,
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        'Tidak Ada Produk yang Cocok',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Coba sesuaikan kata kunci pencarian atau filter yang aktif.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: isDark
                                              ? AppColors.mutedTextDark
                                              : AppColors.mutedTextLight,
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      OutlinedButton(
                                        onPressed: () {
                                          _searchController.clear();
                                          filterCubit.resetFilters();
                                        },
                                        child: const Text('Reset Filter'),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : RefreshIndicator.adaptive(
                                onRefresh: () async {
                                  context
                                      .read<ProductListCubit>()
                                      .loadActiveProducts();
                                },
                                child: ListView.builder(
                                  padding: EdgeInsets.only(
                                    top: 4,
                                    bottom: isApple ? 96 : 88,
                                  ),
                                  itemCount: filteredProducts.length,
                                  itemBuilder: (context, index) {
                                    final product = filteredProducts[index];
                                    final category =
                                        _categoriesMap[product.categoryId];

                                    return ProductListCard(
                                      product: product,
                                      category: category,
                                      dateCalculationService: dateService,
                                      now: widget.now,
                                      onTap: () async {
                                        await context.push(
                                          AppRouter.productDetailPath(
                                              product.id),
                                        );
                                      },
                                    );
                                  },
                                ),
                              ),
                      ),
                    ],
                  );
                },
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  Widget _buildCategoryChip({
    required String label,
    required bool isSelected,
    required bool isDark,
    required VoidCallback onSelected,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      showCheckmark: false,
      backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
      selectedColor: isDark ? AppColors.primaryBlue : AppColors.darkCharcoal,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: isSelected
              ? (isDark ? AppColors.primaryBlue : AppColors.darkCharcoal)
              : (isDark ? AppColors.borderDark : AppColors.borderLight),
          width: 1,
        ),
      ),
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
        color: isSelected
            ? Colors.white
            : (isDark ? AppColors.offWhite : const Color(0xFF4B5563)),
      ),
      onSelected: (_) => onSelected(),
    );
  }
}
