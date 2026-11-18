import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/router/app_router.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../categories/domain/usecases/get_categories.dart';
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

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final getCategories = sl<GetCategories>();
      final list = await getCategories();
      if (mounted) {
        setState(() {
          _categoriesMap = {for (final cat in list) cat.id: cat};
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ProductListCubit>()..loadActiveProducts(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Products'),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () async {
            await context.push(AppRouter.addProduct);
          },
          icon: const Icon(Icons.add),
          label: const Text('Tambah Produk'),
        ),
        body: BlocBuilder<ProductListCubit, ProductListState>(
          builder: (context, state) {
            if (state is ProductListLoading) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            if (state is ProductListError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 48,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Terjadi kesalahan saat memuat data',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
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
                        icon: const Icon(Icons.refresh),
                        label: const Text('Coba Lagi'),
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
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .primary
                              .withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.inventory_2_outlined,
                          size: 64,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Belum Ada Produk',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Mulai catat produk makanan, skincare, atau perlengkapan rumah tangga agar tidak terlewat tanggal kedaluwarsanya.',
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
                        icon: const Icon(Icons.add),
                        label: const Text('Tambah Produk Pertama'),
                      ),
                    ],
                  ),
                ),
              );
            }

            if (state is ProductListLoaded) {
              final products = state.products;

              return RefreshIndicator(
                onRefresh: () async {
                  context.read<ProductListCubit>().loadActiveProducts();
                },
                child: ListView.builder(
                  padding: const EdgeInsets.only(top: 8, bottom: 88),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final product = products[index];
                    final category = _categoriesMap[product.categoryId];

                    return ProductListCard(
                      product: product,
                      category: category,
                      onTap: () async {
                        await context.push(
                          AppRouter.productDetailPath(product.id),
                        );
                      },
                    );
                  },
                ),
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}
