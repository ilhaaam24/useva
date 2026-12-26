import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/platform_adaptive.dart';
import '../../../../core/widgets/ios_surface.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../categories/domain/usecases/get_categories.dart';
import '../../../templates/presentation/bloc/template_list_cubit.dart';
import '../../../templates/presentation/widgets/template_list_sheet.dart';
import '../../domain/entities/product.dart';
import '../../domain/services/date_calculation_service.dart';
import '../../domain/usecases/mark_product_as_consumed.dart';
import '../../domain/usecases/mark_product_as_opened.dart';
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
  final Set<String> _dismissingIds = {};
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
          centerTitle: false,
          title: const Text(
            'My Products',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          actions: [
            IosHeaderAction(
              key: const Key('products_calendar_button'),
              tooltip: 'EXP & PAO Calendar',
              icon: isApple
                  ? CupertinoIcons.calendar
                  : Icons.calendar_month_outlined,
              onPressed: () => context.push(AppRouter.calendar),
            ),
            if (sl.isRegistered<TemplateListCubit>())
              IosHeaderAction(
                key: const Key('products_templates_button'),
                tooltip: 'Product Templates',
                icon: isApple
                    ? CupertinoIcons.bookmark
                    : Icons.bookmarks_outlined,
                onPressed: () async {
                  final selected = await showTemplateListSheet(
                    context: context,
                  );
                  if (selected != null && context.mounted) {
                    await context.push(AppRouter.addProduct, extra: selected);
                  }
                },
              ),
            if (isApple)
              IosHeaderAction(
                tooltip: 'Add Product',
                icon: CupertinoIcons.plus,
                isProminent: true,
                onPressed: () async {
                  await context.push(AppRouter.addProduct);
                },
              ),
            const SizedBox(width: 12),
          ],
        ),
        floatingActionButton: isApple
            ? null
            : BlocSelector<ProductListCubit, ProductListState, bool>(
                selector: (state) => state is ProductListLoaded,
                builder: (context, showFab) {
                  if (!showFab) return const SizedBox.shrink();
                  return FloatingActionButton.extended(
                    heroTag: 'products_add_fab',
                    onPressed: () async {
                      await context.push(AppRouter.addProduct);
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Add Product'),
                  );
                },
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
                        'Failed to load products',
                        style: Theme.of(context).textTheme.titleMedium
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
                        label: const Text('Reload'),
                      ),
                    ],
                  ),
                ),
              );
            }

            if (listState is ProductListEmpty) {
              final mutedColor =
                  isDark ? AppColors.mutedTextDark : AppColors.mutedTextLight;

              return Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 32,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.surfaceDark
                              : AppColors.surfaceLight,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isApple
                              ? CupertinoIcons.archivebox
                              : Icons.inventory_2_outlined,
                          size: 26,
                          color: mutedColor,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No Products Yet',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.3,
                            ),
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primaryBlue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 22,
                            vertical: 12,
                          ),
                          shape: const StadiumBorder(),
                        ),
                        onPressed: () async {
                          await context.push(AppRouter.addProduct);
                        },
                        icon: Icon(
                          isApple ? CupertinoIcons.plus : Icons.add,
                          size: 18,
                        ),
                        label: const Text(
                          'Add Product',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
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
                  final filteredProducts = filterCubit
                      .applyFiltersAndSort(listState.products, now: widget.now)
                      .where((p) => !_dismissingIds.contains(p.id))
                      .toList();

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
                                          'Search name, brand, location...',
                                      borderRadius: BorderRadius.circular(999),
                                      backgroundColor: isDark
                                          ? AppColors.surfaceDark
                                          : AppColors.surfaceLight,
                                      style: TextStyle(
                                        color: isDark
                                            ? AppColors.offWhite
                                            : AppColors.inkLight,
                                      ),
                                      onChanged: filterCubit.setSearchQuery,
                                    )
                                  : SizedBox(
                                      height: 40,
                                      child: TextField(
                                        key: const Key('products_search_field'),
                                        controller: _searchController,
                                        decoration: InputDecoration(
                                          hintText:
                                              'Search name, brand, location...',
                                          prefixIcon: const Icon(
                                            Icons.search,
                                            size: 19,
                                          ),
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 14,
                                                vertical: 0,
                                              ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                            borderSide: BorderSide.none,
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                            borderSide: BorderSide.none,
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                            borderSide: const BorderSide(
                                              color: AppColors.primaryBlue,
                                              width: 1.5,
                                            ),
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
                                                    filterCubit.setSearchQuery(
                                                      '',
                                                    );
                                                  },
                                                )
                                              : null,
                                        ),
                                        onChanged: filterCubit.setSearchQuery,
                                      ),
                                    ),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              key: const Key('products_filter_sort_button'),
                              borderRadius: BorderRadius.circular(999),
                              onTap: () =>
                                  _openFilterSheet(context, filterState),
                              child: Container(
                                height: 40,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                ),
                                decoration: BoxDecoration(
                                  color: filterState.activeSheetFilterCount > 0
                                      ? (isDark
                                            ? AppColors.lightBlue
                                            : AppColors.inkLight)
                                      : (isDark
                                            ? AppColors.surfaceDark
                                            : AppColors.surfaceLight),
                                  borderRadius: BorderRadius.circular(999),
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
                        height: 40,
                        child: ListView(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          scrollDirection: Axis.horizontal,
                          children: [
                            // Quick "Perlu Perhatian" filter chip (Task 8.5)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                key: const Key('filter_attention_chip'),
                                label: const Text('Needs Attention'),
                                selected: filterState.onlyNeedsAttention,
                                showCheckmark: false,
                                backgroundColor: isDark
                                    ? AppColors.surfaceDark
                                    : AppColors.surfaceLight,
                                selectedColor: isDark
                                    ? const Color(0xFF2D1A1E)
                                    : const Color(0xFFFEF2F2),
                                side: BorderSide.none,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(999),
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
                                  label: 'All',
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
                                    onSelected: () =>
                                        filterCubit.selectCategory(
                                          isSelected ? null : category.id,
                                        ),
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
                                '${filteredProducts.length} ${filteredProducts.length == 1 ? 'Product' : 'Products'} · ${filterState.sortOption.displayName}',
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
                                  'Reset Filters',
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
                                        'No Matching Products',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Try adjusting your search or filters.',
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
                                        child: const Text('Reset Filters'),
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

                                    final card = ProductListCard(
                                      product: product,
                                      category: category,
                                      dateCalculationService: dateService,
                                      now: widget.now,
                                      enableHero: true,
                                      onTap: () async {
                                        await context.push(
                                          AppRouter.productDetailPath(
                                            product.id,
                                          ),
                                        );
                                      },
                                    );

                                    final canSwipeOpen =
                                        product.isStored &&
                                        sl.isRegistered<MarkProductAsOpened>();
                                    final canSwipeConsume = sl
                                        .isRegistered<MarkProductAsConsumed>();

                                    if (!canSwipeOpen && !canSwipeConsume) {
                                      return card;
                                    }

                                    return Dismissible(
                                      key: Key('product_swipe_${product.id}'),
                                      direction: canSwipeOpen && canSwipeConsume
                                          ? DismissDirection.horizontal
                                          : (canSwipeConsume
                                                ? DismissDirection.endToStart
                                                : DismissDirection.startToEnd),
                                      background: _buildSwipeActionBackground(
                                        alignment: Alignment.centerLeft,
                                        color: AppColors.primaryBlue,
                                        icon: isApple
                                            ? CupertinoIcons.lock_open
                                            : Icons.lock_open_outlined,
                                        label: 'Mark as Opened',
                                      ),
                                      secondaryBackground:
                                          _buildSwipeActionBackground(
                                            alignment: Alignment.centerRight,
                                            color: const Color(0xFF059669),
                                            icon: isApple
                                                ? CupertinoIcons
                                                      .check_mark_circled
                                                : Icons.check_circle_outline,
                                            label: 'Mark as Consumed',
                                          ),
                                      confirmDismiss: (direction) =>
                                          _confirmSwipeAction(
                                            context,
                                            product: product,
                                            direction: direction,
                                          ),
                                      onDismissed: (_) {
                                        setState(() {
                                          _dismissingIds.add(product.id);
                                        });
                                        _completeSwipeConsume(
                                          context,
                                          product: product,
                                        );
                                      },
                                      child: card,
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

  Future<bool> _confirmSwipeAction(
    BuildContext context, {
    required Product product,
    required DismissDirection direction,
  }) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    HapticFeedback.mediumImpact();

    if (direction == DismissDirection.startToEnd) {
      if (!product.isStored || !sl.isRegistered<MarkProductAsOpened>()) {
        return false;
      }
      try {
        await sl<MarkProductAsOpened>()(product);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('"${product.name}" marked as Opened (In Use).'),
              backgroundColor: isDark
                  ? AppColors.surfaceDark
                  : AppColors.darkCharcoal,
            ),
          );
        }
      } catch (_) {}
      // Keep item in list; Drift stream refreshes status badge to In Use
      return false;
    }

    if (direction == DismissDirection.endToStart &&
        sl.isRegistered<MarkProductAsConsumed>()) {
      return PlatformAdaptive.showConfirmationDialog(
        context: context,
        title: 'Mark Product as Consumed',
        content:
            'Mark "${product.name}" as consumed? It will be moved to History.',
        confirmLabel: 'Mark as Consumed',
        cancelLabel: 'Cancel',
      );
    }

    return false;
  }

  Future<void> _completeSwipeConsume(
    BuildContext context, {
    required Product product,
  }) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    try {
      await sl<MarkProductAsConsumed>()(product);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('"${product.name}" moved to History.'),
            backgroundColor: isDark
                ? AppColors.surfaceDark
                : AppColors.darkCharcoal,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _dismissingIds.remove(product.id);
        });
      }
    }
  }

  Widget _buildSwipeActionBackground({
    required Alignment alignment,
    required Color color,
    required IconData icon,
    required String label,
  }) {
    final isLeft = alignment == Alignment.centerLeft;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 18),
      alignment: alignment,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isLeft) ...[
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ] else ...[
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            const SizedBox(width: 8),
            Icon(icon, color: Colors.white, size: 20),
          ],
        ],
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
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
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
