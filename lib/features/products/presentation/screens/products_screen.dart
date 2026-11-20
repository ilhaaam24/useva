import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/platform_adaptive.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../categories/domain/usecases/get_categories.dart';
import '../../domain/entities/product.dart';
import '../../domain/services/date_calculation_service.dart';
import '../bloc/product_list_cubit.dart';
import '../bloc/product_list_state.dart';
import '../widgets/product_list_card.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  Map<String, Category> _categoriesMap = {};
  List<Category> _categoriesList = [];
  String? _selectedCategoryId;
  String _searchQuery = '';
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

  List<Product> _filterProducts(List<Product> products) {
    return products.where((product) {
      if (_selectedCategoryId != null &&
          product.categoryId != _selectedCategoryId) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        final nameMatch = product.name.toLowerCase().contains(query);
        final brandMatch =
            product.brand != null &&
            product.brand!.toLowerCase().contains(query);
        final locMatch =
            product.storageLocation != null &&
            product.storageLocation!.toLowerCase().contains(query);
        if (!nameMatch && !brandMatch && !locMatch) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isApple = PlatformAdaptive.isIOS(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocProvider(
      create: (_) => sl<ProductListCubit>()..loadActiveProducts(),
      child: Scaffold(
        appBar: AppBar(
          centerTitle: isApple,
          title: const Text('My Products'),
          actions: [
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
          builder: (context, state) {
            if (state is ProductListLoading) {
              return const Center(child: CircularProgressIndicator.adaptive());
            }

            if (state is ProductListError) {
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
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        state.message,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.outline,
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

            if (state is ProductListEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.subtleDark : AppColors.subtleLight,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isDark ? AppColors.borderDark : AppColors.borderLight,
                            width: 1,
                          ),
                        ),
                        child: Icon(
                          isApple
                              ? CupertinoIcons.archivebox
                              : Icons.inventory_2_outlined,
                          size: 50,
                          color: isDark ? AppColors.lightBlue : AppColors.primaryBlue,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Belum Ada Produk',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Mulai catat produk makanan, skincare, atau kebutuhan rumah tangga untuk memantau tanggal EXP dan PAO.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.outline,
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

            if (state is ProductListLoaded) {
              final allProducts = state.products;
              final filteredProducts = _filterProducts(allProducts);

              return Column(
                children: [
                  // --- Search and Category Filter Section ---
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: isApple
                        ? CupertinoSearchTextField(
                            controller: _searchController,
                            placeholder: 'Cari nama, brand, lokasi...',
                            style: TextStyle(
                              color: isDark
                                  ? AppColors.offWhite
                                  : AppColors.darkCharcoal,
                            ),
                            onChanged: (val) {
                              setState(() {
                                _searchQuery = val.trim();
                              });
                            },
                          )
                        : TextField(
                            controller: _searchController,
                            decoration: InputDecoration(
                              hintText: 'Cari nama, brand, lokasi...',
                              prefixIcon: const Icon(Icons.search, size: 20),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              suffixIcon: _searchQuery.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear, size: 18),
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() => _searchQuery = '');
                                      },
                                    )
                                  : null,
                            ),
                            onChanged: (val) {
                              setState(() {
                                _searchQuery = val.trim();
                              });
                            },
                          ),
                  ),

                  // Category Filter Chips
                  if (_categoriesList.isNotEmpty)
                    SizedBox(
                      height: 44,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        scrollDirection: Axis.horizontal,
                        itemCount: _categoriesList.length + 1,
                        separatorBuilder: (context, index) =>
                            const SizedBox(width: 8),
                        itemBuilder: (context, idx) {
                          if (idx == 0) {
                            final isSelected = _selectedCategoryId == null;
                            return ChoiceChip(
                              label: const Text('Semua'),
                              selected: isSelected,
                              showCheckmark: false,
                              backgroundColor: isDark
                                  ? AppColors.surfaceDark
                                  : AppColors.surfaceLight,
                              selectedColor: isDark
                                  ? AppColors.primaryBlue
                                  : AppColors.darkCharcoal,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                                side: BorderSide(
                                  color: isSelected
                                      ? (isDark
                                          ? AppColors.primaryBlue
                                          : AppColors.darkCharcoal)
                                      : (isDark
                                          ? AppColors.borderDark
                                          : AppColors.borderLight),
                                  width: 1,
                                ),
                              ),
                              labelStyle: TextStyle(
                                fontSize: 13,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: isSelected
                                    ? Colors.white
                                    : (isDark
                                        ? AppColors.offWhite
                                        : const Color(0xFF4B5563)),
                              ),
                              onSelected: (_) {
                                setState(() => _selectedCategoryId = null);
                              },
                            );
                          }

                          final category = _categoriesList[idx - 1];
                          final isSelected = _selectedCategoryId == category.id;

                          return ChoiceChip(
                            label: Text(category.name),
                            selected: isSelected,
                            showCheckmark: false,
                            backgroundColor: isDark
                                ? AppColors.surfaceDark
                                : AppColors.surfaceLight,
                            selectedColor: isDark
                                ? AppColors.primaryBlue
                                : AppColors.darkCharcoal,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: BorderSide(
                                color: isSelected
                                    ? (isDark
                                        ? AppColors.primaryBlue
                                        : AppColors.darkCharcoal)
                                    : (isDark
                                        ? AppColors.borderDark
                                        : AppColors.borderLight),
                                width: 1,
                              ),
                            ),
                            labelStyle: TextStyle(
                              fontSize: 13,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: isSelected
                                  ? Colors.white
                                  : (isDark
                                      ? AppColors.offWhite
                                      : const Color(0xFF4B5563)),
                            ),
                            onSelected: (_) {
                              setState(() {
                                _selectedCategoryId = isSelected
                                    ? null
                                    : category.id;
                              });
                            },
                          );
                        },
                      ),
                    ),

                  const SizedBox(height: 4),

                  // Product Count & Active Filter Indicator
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${filteredProducts.length} Produk',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Theme.of(context).colorScheme.outline,
                          ),
                        ),
                        if (_selectedCategoryId != null ||
                            _searchQuery.isNotEmpty)
                          GestureDetector(
                            onTap: () {
                              _searchController.clear();
                              setState(() {
                                _selectedCategoryId = null;
                                _searchQuery = '';
                              });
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

                  // Products List / No Matches State
                  Expanded(
                    child: filteredProducts.isEmpty
                        ? Center(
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
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Coba sesuaikan kata kunci pencarian atau kategori filter.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .outline,
                                    ),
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
                                  dateCalculationService:
                                      sl.isRegistered<DateCalculationService>()
                                          ? sl<DateCalculationService>()
                                          : const DateCalculationService(),
                                  onTap: () async {
                                    await context.push(
                                      AppRouter.productDetailPath(product.id),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                  ),
                ],
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}
