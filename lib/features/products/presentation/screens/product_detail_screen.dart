import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../bloc/product_detail_cubit.dart';
import '../bloc/product_detail_state.dart';

class ProductDetailScreen extends StatelessWidget {
  final String productId;

  const ProductDetailScreen({super.key, required this.productId});

  IconData _getCategoryIcon(String? iconName) {
    switch (iconName) {
      case 'fastfood':
      case 'restaurant':
        return Icons.restaurant_outlined;
      case 'spa':
      case 'face':
        return Icons.spa_outlined;
      case 'home':
      case 'cleaning_services':
        return Icons.home_outlined;
      case 'soap':
      case 'sanitizer':
        return Icons.soap_outlined;
      default:
        return Icons.category_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormatter = DateFormat('dd MMMM yyyy');
    final currencyFormatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp',
      decimalDigits: 0,
    );

    return BlocProvider(
      create: (_) => sl<ProductDetailCubit>()..loadProduct(productId),
      child: BlocBuilder<ProductDetailCubit, ProductDetailState>(
        builder: (context, state) {
          if (state is ProductDetailLoading) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          if (state is ProductDetailNotFound) {
            return Scaffold(
              appBar: AppBar(title: const Text('Detail Produk')),
              body: const Center(
                child: Text('Produk tidak ditemukan atau telah dihapus.'),
              ),
            );
          }

          if (state is ProductDetailError) {
            return Scaffold(
              appBar: AppBar(title: const Text('Detail Produk')),
              body: Center(child: Text(state.message)),
            );
          }

          if (state is ProductDetailLoaded) {
            final product = state.product;
            final category = state.category;

            return Scaffold(
              appBar: AppBar(
                title: const Text('Detail Produk'),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    tooltip: 'Edit Produk',
                    onPressed: () {
                      context.push(AppRouter.editProductPath(product.id));
                    },
                  ),
                ],
              ),
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // --- Header Info Card ---
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: Theme.of(context)
                            .colorScheme
                            .outlineVariant
                            .withValues(alpha: 0.5),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: AppColors.primaryBlue
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  _getCategoryIcon(category?.icon),
                                  color: AppColors.primaryBlue,
                                  size: 30,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      product.name,
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    if (product.brand != null &&
                                        product.brand!.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        product.brand!,
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .outline,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              Chip(
                                avatar: Icon(
                                  _getCategoryIcon(category?.icon),
                                  size: 16,
                                ),
                                label: Text(category?.name ?? 'Kategori Lain'),
                              ),
                              Chip(
                                avatar: const Icon(Icons.info_outline, size: 16),
                                label: Text(
                                  'Status: ${product.lifecycleStatus.displayName}',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // --- Section: Tanggal EXP & PAO (PRD 5.3 & 9.3) ---
                  Text(
                    'Pemantauan Kedaluwarsa & PAO',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),

                  // EXP Card
                  _buildDetailTile(
                    context: context,
                    icon: Icons.event_busy_outlined,
                    iconColor: AppColors.primaryBlue,
                    title: 'Tanggal Kedaluwarsa (EXP)',
                    value: product.expiryDate != null
                        ? dateFormatter.format(product.expiryDate!)
                        : 'Tidak dicatat',
                    subtitle: 'Tanggal batas penggunaan dari kemasan produk.',
                  ),
                  const SizedBox(height: 8),

                  // PAO Card
                  _buildDetailTile(
                    context: context,
                    icon: Icons.timelapse_outlined,
                    iconColor: AppColors.skincareAndBeauty,
                    title: 'Period After Opening (PAO)',
                    value: product.paoValue != null
                        ? '${product.paoValue} ${product.paoUnit?.displayName ?? "Bulan"}'
                        : 'Tidak ada batas PAO',
                    subtitle:
                        'Masa ketahanan produk setelah kemasan pertama dibuka.',
                  ),
                  const SizedBox(height: 8),

                  // Opened Date Card
                  _buildDetailTile(
                    context: context,
                    icon: Icons.lock_open_outlined,
                    iconColor: AppColors.info,
                    title: 'Tanggal Dibuka',
                    value: product.openedDate != null
                        ? dateFormatter.format(product.openedDate!)
                        : 'Belum dibuka',
                    subtitle: 'Waktu pertama kali produk mulai digunakan.',
                  ),

                  const SizedBox(height: 20),

                  // --- Section: Penyimpanan & Jumlah ---
                  Text(
                    'Penyimpanan & Kuantitas',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: Theme.of(context)
                            .colorScheme
                            .outlineVariant
                            .withValues(alpha: 0.5),
                      ),
                    ),
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.numbers_outlined),
                          title: const Text('Jumlah Stok'),
                          trailing: Text(
                            product.quantity != null
                                ? '${product.quantity} ${product.unit ?? ""}'
                                : '-',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.place_outlined),
                          title: const Text('Lokasi Penyimpanan'),
                          trailing: Text(
                            product.storageLocation ?? 'Belum diatur',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // --- Section: Riwayat Pembelian & Catatan ---
                  Text(
                    'Informasi Pembelian & Catatan',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: Theme.of(context)
                            .colorScheme
                            .outlineVariant
                            .withValues(alpha: 0.5),
                      ),
                    ),
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.calendar_today_outlined),
                          title: const Text('Tanggal Pembelian'),
                          trailing: Text(
                            product.purchaseDate != null
                                ? dateFormatter.format(product.purchaseDate!)
                                : '-',
                          ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.attach_money_outlined),
                          title: const Text('Harga Pembelian'),
                          trailing: Text(
                            product.purchasePrice != null
                                ? currencyFormatter.format(product.purchasePrice)
                                : '-',
                          ),
                        ),
                        if (product.notes != null &&
                            product.notes!.isNotEmpty) ...[
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(Icons.notes_outlined),
                            title: const Text('Catatan'),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(product.notes!),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildDetailTile({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
    required String subtitle,
  }) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: Theme.of(context)
              .colorScheme
              .outlineVariant
              .withValues(alpha: 0.5),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: iconColor, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13,
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
