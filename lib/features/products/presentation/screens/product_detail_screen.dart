import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/platform_adaptive.dart';
import '../../domain/entities/product.dart';
import '../../domain/services/consumption_duration_service.dart';
import '../../domain/services/date_calculation_service.dart';
import '../../domain/usecases/decrease_product_quantity.dart';
import '../../../templates/domain/entities/product_template.dart';
import '../bloc/product_detail_cubit.dart';
import '../bloc/product_detail_state.dart';
import '../widgets/lifecycle_timeline_widget.dart';
import '../widgets/pao_info_button.dart';
import '../widgets/product_countdown_bar.dart';

class ProductDetailScreen extends StatelessWidget {
  final String productId;
  final DateCalculationService? dateCalculationService;
  final DateTime? now;

  const ProductDetailScreen({
    super.key,
    required this.productId,
    this.dateCalculationService,
    this.now,
  });

  IconData _getCategoryIcon(BuildContext context, String? iconName) {
    final isApple = PlatformAdaptive.isIOS(context);
    switch (iconName) {
      case 'fastfood':
      case 'restaurant':
        return isApple ? CupertinoIcons.cart : Icons.restaurant_outlined;
      case 'spa':
      case 'face':
        return isApple ? CupertinoIcons.sparkles : Icons.spa_outlined;
      case 'home':
      case 'cleaning_services':
        return isApple ? CupertinoIcons.house : Icons.home_outlined;
      case 'soap':
      case 'sanitizer':
        return isApple ? CupertinoIcons.drop : Icons.soap_outlined;
      default:
        return isApple ? CupertinoIcons.tag : Icons.category_outlined;
    }
  }

  Color _getCategoryColor(String? categoryId) {
    switch (categoryId) {
      case 'cat_food_beverage':
        return AppColors.foodAndBeverage;
      case 'cat_skincare_beauty':
        return AppColors.skincareAndBeauty;
      case 'cat_household':
        return AppColors.household;
      case 'cat_personal_care':
        return AppColors.personalCare;
      default:
        return AppColors.other;
    }
  }

  Future<void> _confirmDelete(BuildContext context, Product product) async {
    final confirmed = await PlatformAdaptive.showConfirmationDialog(
      context: context,
      title: 'Hapus Produk',
      content:
          'Apakah Anda yakin ingin menghapus produk "${product.name}"? Data yang dihapus tidak dapat dikembalikan.',
      confirmLabel: 'Hapus',
      cancelLabel: 'Batal',
      isDestructive: true,
    );

    if (confirmed && context.mounted) {
      await context.read<ProductDetailCubit>().deleteCurrentProduct(product.id);
    }
  }

  Future<void> _showMarkOpenedDialog(
    BuildContext context,
    Product product,
  ) async {
    final cubit = context.read<ProductDetailCubit>();
    final dateFormatter = DateFormat('dd MMMM yyyy');
    DateTime selectedDate = now ?? DateTime.now();

    final confirmedDate = await showDialog<DateTime>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final isDark = Theme.of(ctx).brightness == Brightness.dark;
            return AlertDialog(
              title: const Text('Tandai Produk Dibuka'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pilih tanggal pertama kali kemasan "${product.name}" dibuka. Tanggal PAO akan dihitung otomatis.',
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark
                          ? AppColors.mutedTextDark
                          : AppColors.mutedTextLight,
                    ),
                  ),
                  const SizedBox(height: 14),
                  InkWell(
                    key: const Key('opened_date_picker_row'),
                    borderRadius: BorderRadius.circular(10),
                    onTap: () async {
                      final picked = await PlatformAdaptive.pickDate(
                        context: ctx,
                        initialDate: selectedDate,
                        firstDate: product.purchaseDate ?? DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) {
                        setModalState(() => selectedDate = picked);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.subtleDark
                            : AppColors.subtleLight,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isDark
                              ? AppColors.borderDark
                              : AppColors.borderLight,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 18,
                            color: AppColors.primaryBlue,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              dateFormatter.format(selectedDate),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            'Ubah',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? AppColors.lightBlue
                                  : AppColors.primaryBlue,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(null),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  key: const Key('confirm_mark_opened_button'),
                  onPressed: () => Navigator.of(dialogCtx).pop(selectedDate),
                  child: const Text('Tandai Dibuka'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmedDate != null && context.mounted) {
      await cubit.markAsOpened(openedDate: confirmedDate);
    }
  }

  Future<void> _confirmMarkConsumed(
    BuildContext context,
    Product product,
  ) async {
    final cubit = context.read<ProductDetailCubit>();
    var addToShopping = false;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            return AlertDialog(
              title: const Text('Tandai Produk Habis'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tandai "${product.name}" sebagai sudah habis digunakan (Consumed)? Produk akan dipindahkan ke halaman History.',
                  ),
                  const SizedBox(height: 10),
                  CheckboxListTile(
                    key: const Key('add_to_shopping_list_checkbox'),
                    value: addToShopping,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    dense: true,
                    title: const Text(
                      'Tambah ke Shopping List?',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    onChanged: (val) {
                      setDialogState(() => addToShopping = val ?? false);
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(false),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(true),
                  child: const Text('Tandai Habis'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed == true && context.mounted) {
      await cubit.markAsConsumed(alsoAddToShoppingList: addToShopping);
    }
  }

  Future<void> _confirmMarkDiscarded(
    BuildContext context,
    Product product,
  ) async {
    final cubit = context.read<ProductDetailCubit>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    DiscardReason? selectedReason;
    var addToShopping = false;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            return AlertDialog(
              title: const Text('Tandai Produk Dibuang'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tandai "${product.name}" sebagai dibuang (Discarded)? Produk akan dipindahkan ke halaman History.',
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Alasan dibuang (opsional):',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? AppColors.mutedTextDark
                            : AppColors.mutedTextLight,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: DiscardReason.values.map((reason) {
                        final isSelected = selectedReason == reason;
                        return ChoiceChip(
                          key: Key('discard_reason_${reason.name}'),
                          label: Text(reason.displayName),
                          selected: isSelected,
                          showCheckmark: false,
                          backgroundColor: isDark
                              ? AppColors.subtleDark
                              : AppColors.subtleLight,
                          selectedColor: isDark
                              ? const Color(0xFF991B1B)
                              : const Color(0xFFDC2626),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: BorderSide(
                              color: isSelected
                                  ? (isDark
                                        ? const Color(0xFFFCA5A5)
                                        : const Color(0xFFDC2626))
                                  : (isDark
                                        ? AppColors.borderDark
                                        : AppColors.borderLight),
                              width: 1,
                            ),
                          ),
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: isSelected
                                ? Colors.white
                                : (isDark
                                      ? AppColors.offWhite
                                      : AppColors.darkCharcoal),
                          ),
                          onSelected: (selected) {
                            setDialogState(() {
                              selectedReason = selected ? reason : null;
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    CheckboxListTile(
                      key: const Key('add_to_shopping_list_checkbox'),
                      value: addToShopping,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      dense: true,
                      title: const Text(
                        'Tambah ke Shopping List?',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      onChanged: (val) {
                        setDialogState(() => addToShopping = val ?? false);
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(false),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => Navigator.of(dialogCtx).pop(true),
                  child: const Text('Buang Produk'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed == true && context.mounted) {
      await cubit.markAsDiscarded(
        reason: selectedReason,
        alsoAddToShoppingList: addToShopping,
      );
    }
  }

  Future<void> _showDecreaseQuantityDialog(
    BuildContext context,
    Product product,
  ) async {
    final currentQty = product.quantity;
    if (currentQty == null || currentQty <= 0) return;

    final cubit = context.read<ProductDetailCubit>();
    final usedAmount = await showDialog<double>(
      context: context,
      builder: (_) =>
          _DecreaseQuantityDialog(currentQty: currentQty, unit: product.unit),
    );

    if (usedAmount != null && context.mounted) {
      await cubit.decreaseQuantity(usedAmount);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isApple = PlatformAdaptive.isIOS(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dateFormatter = DateFormat('dd MMMM yyyy');
    final currencyFormatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    return BlocProvider(
      create: (_) => sl<ProductDetailCubit>()..loadProduct(productId),
      child: BlocConsumer<ProductDetailCubit, ProductDetailState>(
        listener: (context, state) {
          if (state is ProductDetailDeleted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Produk "${state.productName}" berhasil dihapus'),
                backgroundColor: isDark
                    ? AppColors.surfaceDark
                    : AppColors.darkCharcoal,
              ),
            );
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              try {
                context.pop();
              } catch (_) {}
            }
          } else if (state is ProductDetailLoaded &&
              state.actionMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.actionMessage!),
                backgroundColor: isDark
                    ? AppColors.surfaceDark
                    : AppColors.darkCharcoal,
              ),
            );
          } else if (state is ProductDetailError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is ProductDetailLoading) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator.adaptive()),
            );
          }

          if (state is ProductDetailNotFound) {
            return Scaffold(
              appBar: AppBar(
                centerTitle: isApple,
                title: const Text('Detail Produk'),
              ),
              body: const Center(
                child: Text('Produk tidak ditemukan atau telah dihapus.'),
              ),
            );
          }

          if (state is ProductDetailError) {
            return Scaffold(
              appBar: AppBar(
                centerTitle: isApple,
                title: const Text('Detail Produk'),
              ),
              body: Center(child: Text(state.message)),
            );
          }

          if (state is ProductDetailLoaded) {
            final product = state.product;
            final category = state.category;
            final catColor = _getCategoryColor(product.categoryId);
            final dateService =
                dateCalculationService ??
                (sl.isRegistered<DateCalculationService>()
                    ? sl<DateCalculationService>()
                    : const DateCalculationService());
            final paoEndDate = dateService.calculatePaoEndDateForProduct(
              product,
            );
            final relevantInfo = dateService.getRelevantDateInfo(product);
            final dateStatus = dateService.getDateStatus(product, now: now);
            final dateStatusLabel = dateService.getDateStatusLabel(
              product,
              now: now,
            );

            return Scaffold(
              appBar: AppBar(
                centerTitle: isApple,
                title: const Text('Detail Produk'),
                actions: [
                  if (isApple) ...[
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      onPressed: () {
                        context.push(AppRouter.editProductPath(product.id));
                      },
                      child: const Text('Edit'),
                    ),
                    CupertinoButton(
                      key: const Key('delete_product_button'),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      onPressed: () => _confirmDelete(context, product),
                      child: const Icon(
                        CupertinoIcons.trash,
                        color: CupertinoColors.destructiveRed,
                        size: 20,
                      ),
                    ),
                  ] else ...[
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      tooltip: 'Edit Produk',
                      onPressed: () {
                        context.push(AppRouter.editProductPath(product.id));
                      },
                    ),
                    IconButton(
                      key: const Key('delete_product_button'),
                      icon: const Icon(Icons.delete_outline),
                      tooltip: 'Hapus Produk',
                      color: Theme.of(context).colorScheme.error,
                      onPressed: () => _confirmDelete(context, product),
                    ),
                  ],
                ],
              ),
              body: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                children: [
                  // --- Product Photo Hero ---
                  if (product.imagePath != null &&
                      product.imagePath!.isNotEmpty) ...[
                    GestureDetector(
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (ctx) => Dialog(
                            backgroundColor: Colors.transparent,
                            insetPadding: const EdgeInsets.all(16),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: InteractiveViewer(
                                child: Image.file(
                                  File(product.imagePath!),
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                      child: Container(
                        height: 200,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.subtleDark
                              : AppColors.subtleLight,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isDark
                                ? AppColors.borderDark
                                : AppColors.borderLight,
                            width: 1,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(13),
                          child: Hero(
                            tag: 'product_photo_${product.id}',
                            child: Image.file(
                              File(product.imagePath!),
                              fit: BoxFit.cover,
                              key: const Key('product_detail_image'),
                              errorBuilder: (context, error, stackTrace) =>
                                  Center(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.broken_image_outlined,
                                          size: 36,
                                          color: isDark
                                              ? AppColors.mutedTextDark
                                              : AppColors.mutedTextLight,
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'Gambar tidak dapat dimuat',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: isDark
                                                ? AppColors.mutedTextDark
                                                : AppColors.mutedTextLight,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // --- Header Surface ---
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.surfaceDark
                          : AppColors.surfaceLight,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isDark
                            ? AppColors.borderDark
                            : AppColors.borderLight,
                        width: 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.subtleDark
                                    : AppColors.subtleLight,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isDark
                                      ? AppColors.borderDark
                                      : AppColors.borderLight,
                                  width: 1,
                                ),
                              ),
                              child: Icon(
                                _getCategoryIcon(context, category?.icon),
                                color: catColor,
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    product.name,
                                    style: TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.bold,
                                      color: isDark
                                          ? AppColors.offWhite
                                          : AppColors.darkCharcoal,
                                    ),
                                  ),
                                  if (product.brand != null &&
                                      product.brand!.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      product.brand!,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: isDark
                                            ? AppColors.mutedTextDark
                                            : AppColors.mutedTextLight,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _buildInfoChip(
                              context: context,
                              icon: _getCategoryIcon(context, category?.icon),
                              label: category?.name ?? 'Kategori Lain',
                              color: catColor,
                            ),
                            _buildInfoChip(
                              context: context,
                              icon: isApple
                                  ? CupertinoIcons.info
                                  : Icons.info_outline,
                              label:
                                  'Status: ${product.lifecycleStatus.displayName}',
                              color:
                                  product.lifecycleStatus ==
                                      LifecycleStatus.stored
                                  ? AppColors.other
                                  : AppColors.safe,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // --- Section: Aksi Siklus Hidup (Task 6.7 & 6.8) ---
                  _buildLifecycleActionSection(
                    context: context,
                    product: product,
                    dateFormatter: dateFormatter,
                    isApple: isApple,
                    isDark: isDark,
                  ),

                  const SizedBox(height: 20),

                  // --- Section: Tanggal EXP & PAO ---
                  Text(
                    'Pemantauan Kedaluwarsa & PAO',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? AppColors.mutedTextDark
                          : AppColors.mutedTextLight,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Status Banner for Next Relevant Date
                  if (relevantInfo != null) ...[
                    _buildDateStatusBanner(
                      context: context,
                      product: product,
                      relevantInfo: relevantInfo,
                      status: dateStatus,
                      label: dateStatusLabel,
                      dateText: dateFormatter.format(relevantInfo.date),
                    ),
                    const SizedBox(height: 8),
                  ],

                  // EXP Card
                  _buildDetailTile(
                    context: context,
                    icon: isApple
                        ? CupertinoIcons.calendar_badge_minus
                        : Icons.event_busy_outlined,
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
                    icon: isApple
                        ? CupertinoIcons.timer
                        : Icons.timelapse_outlined,
                    iconColor: AppColors.skincareAndBeauty,
                    title: 'Period After Opening (PAO)',
                    titleTrailing: const PaoInfoButton(),
                    value: product.paoValue != null
                        ? '${product.paoValue} ${product.paoUnit?.displayName ?? "Bulan"}'
                        : 'Tidak ada batas PAO',
                    subtitle:
                        'Masa ketahanan produk setelah kemasan pertama dibuka.',
                    extraWidget: paoEndDate != null
                        ? Container(
                            key: const Key('product_detail_pao_end_date'),
                            margin: const EdgeInsets.only(top: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.subtleDark
                                  : AppColors.subtleLight,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isDark
                                    ? AppColors.borderDark
                                    : AppColors.borderLight,
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isApple
                                      ? CupertinoIcons.calendar_today
                                      : Icons.event_available_outlined,
                                  size: 14,
                                  color: AppColors.skincareAndBeauty,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'Estimasi PAO berakhir: ${dateFormatter.format(paoEndDate)}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: isDark
                                          ? AppColors.offWhite
                                          : AppColors.darkCharcoal,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : (product.paoValue != null
                              ? Padding(
                                  key: const Key(
                                    'product_detail_pao_pending_hint',
                                  ),
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    'Tandai dibuka untuk mulai menghitung batas PAO.',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: isDark
                                          ? AppColors.lightBlue
                                          : AppColors.primaryBlue,
                                    ),
                                  ),
                                )
                              : null),
                  ),
                  const SizedBox(height: 8),

                  // Opened Date Card
                  _buildDetailTile(
                    context: context,
                    icon: isApple
                        ? CupertinoIcons.lock_open
                        : Icons.lock_open_outlined,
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
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? AppColors.mutedTextDark
                          : AppColors.mutedTextLight,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.surfaceDark
                          : AppColors.surfaceLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark
                            ? AppColors.borderDark
                            : AppColors.borderLight,
                        width: 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        ListTile(
                          dense: true,
                          leading: Icon(
                            isApple
                                ? CupertinoIcons.number
                                : Icons.numbers_outlined,
                            size: 20,
                            color: isDark
                                ? AppColors.mutedTextDark
                                : AppColors.mutedTextLight,
                          ),
                          title: const Text('Jumlah Stok'),
                          trailing: Text(
                            key: const Key('product_detail_quantity_value'),
                            product.quantity != null
                                ? '${DecreaseProductQuantity.formatQuantity(product.quantity!)}${product.unit != null && product.unit!.isNotEmpty ? " ${product.unit}" : ""}'
                                : '-',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        Divider(
                          height: 1,
                          thickness: 1,
                          indent: 52,
                          color: isDark
                              ? AppColors.borderDark
                              : AppColors.borderLight,
                        ),
                        ListTile(
                          dense: true,
                          leading: Icon(
                            isApple
                                ? CupertinoIcons.location
                                : Icons.place_outlined,
                            size: 20,
                            color: isDark
                                ? AppColors.mutedTextDark
                                : AppColors.mutedTextLight,
                          ),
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
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? AppColors.mutedTextDark
                          : AppColors.mutedTextLight,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.surfaceDark
                          : AppColors.surfaceLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark
                            ? AppColors.borderDark
                            : AppColors.borderLight,
                        width: 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        ListTile(
                          dense: true,
                          leading: Icon(
                            isApple
                                ? CupertinoIcons.calendar
                                : Icons.calendar_today_outlined,
                            size: 20,
                            color: isDark
                                ? AppColors.mutedTextDark
                                : AppColors.mutedTextLight,
                          ),
                          title: const Text('Tanggal Pembelian'),
                          trailing: Text(
                            product.purchaseDate != null
                                ? dateFormatter.format(product.purchaseDate!)
                                : '-',
                          ),
                        ),
                        Divider(
                          height: 1,
                          thickness: 1,
                          indent: 52,
                          color: isDark
                              ? AppColors.borderDark
                              : AppColors.borderLight,
                        ),
                        ListTile(
                          dense: true,
                          leading: Icon(
                            isApple
                                ? CupertinoIcons.money_dollar
                                : Icons.attach_money_outlined,
                            size: 20,
                            color: isDark
                                ? AppColors.mutedTextDark
                                : AppColors.mutedTextLight,
                          ),
                          title: const Text('Harga Pembelian'),
                          trailing: Text(
                            product.purchasePrice != null
                                ? currencyFormatter.format(
                                    product.purchasePrice,
                                  )
                                : '-',
                          ),
                        ),
                        if (product.notes != null &&
                            product.notes!.isNotEmpty) ...[
                          Divider(
                            height: 1,
                            thickness: 1,
                            indent: 52,
                            color: isDark
                                ? AppColors.borderDark
                                : AppColors.borderLight,
                          ),
                          ListTile(
                            dense: true,
                            leading: Icon(
                              isApple
                                  ? CupertinoIcons.doc_text
                                  : Icons.notes_outlined,
                              size: 20,
                              color: isDark
                                  ? AppColors.mutedTextDark
                                  : AppColors.mutedTextLight,
                            ),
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

                  const SizedBox(height: 20),

                  // --- Section: Lifecycle Timeline (Task 6.11) ---
                  Text(
                    'Riwayat Siklus Hidup',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? AppColors.mutedTextDark
                          : AppColors.mutedTextLight,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  LifecycleTimelineWidget(
                    product: product,
                    events: state.events,
                  ),

                  const SizedBox(height: 24),

                  // --- Section: Save as Template (Task 10.4) ---
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: const Key('save_as_template_button'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: isDark
                            ? AppColors.lightBlue
                            : AppColors.primaryBlue,
                        side: BorderSide(
                          color: isDark
                              ? AppColors.borderDark
                              : AppColors.borderLight,
                          width: 1,
                        ),
                        backgroundColor: isDark
                            ? AppColors.surfaceDark
                            : AppColors.surfaceLight,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () {
                        context
                            .read<ProductDetailCubit>()
                            .saveCurrentProductAsTemplate();
                      },
                      icon: Icon(
                        isApple
                            ? CupertinoIcons.bookmark
                            : Icons.bookmark_add_outlined,
                        size: 18,
                      ),
                      label: const Text(
                        'Simpan sebagai Template',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // --- Section: Delete Action Button ---
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: isDark
                            ? const Color(0xFFF87171)
                            : const Color(0xFFDC2626),
                        side: BorderSide(
                          color: isDark
                              ? const Color(0xFF7F1D1D)
                              : const Color(0xFFFCA5A5),
                          width: 1,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () => _confirmDelete(context, product),
                      icon: Icon(
                        isApple ? CupertinoIcons.trash : Icons.delete_outline,
                        size: 18,
                      ),
                      label: const Text(
                        'Hapus Produk',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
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

  Widget _buildLifecycleActionSection({
    required BuildContext context,
    required Product product,
    required DateFormat dateFormatter,
    required bool isApple,
    required bool isDark,
  }) {
    if (!product.isActive) {
      final isConsumed = product.lifecycleStatus == LifecycleStatus.consumed;
      final completedDate = isConsumed
          ? (product.consumedAt ?? product.updatedAt)
          : (product.discardedAt ?? product.updatedAt);

      final bgColor = isConsumed
          ? (isDark ? const Color(0xFF142921) : const Color(0xFFECFDF5))
          : (isDark ? const Color(0xFF2D1A1E) : const Color(0xFFFEF2F2));
      final borderColor = isConsumed
          ? (isDark ? const Color(0xFF065F46) : const Color(0xFFA7F3D0))
          : (isDark ? const Color(0xFF991B1B) : const Color(0xFFFCA5A5));
      final textColor = isConsumed
          ? (isDark ? const Color(0xFF6EE7B7) : const Color(0xFF065F46))
          : (isDark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C));

      final durationService = sl.isRegistered<ConsumptionDurationService>()
          ? sl<ConsumptionDurationService>()
          : const ConsumptionDurationService();
      final usageDurationLabel = isConsumed
          ? durationService.formatUsageLabel(product)
          : null;
      final discardReasonLabel = !isConsumed && product.discardReason != null
          ? 'Alasan dibuang: ${product.discardReason!.displayName}'
          : null;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            key: const Key('lifecycle_completed_banner'),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor, width: 1),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(
                    isConsumed
                        ? (isApple
                              ? CupertinoIcons.check_mark_circled_solid
                              : Icons.check_circle_outline)
                        : (isApple
                              ? CupertinoIcons.xmark_circle_fill
                              : Icons.cancel_outlined),
                    size: 20,
                    color: textColor,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isConsumed
                            ? 'Produk telah ditandai Habis pada ${dateFormatter.format(completedDate)}'
                            : 'Produk telah ditandai Dibuang pada ${dateFormatter.format(completedDate)}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                      if (usageDurationLabel != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          usageDurationLabel,
                          key: const Key('detail_usage_duration'),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: textColor,
                          ),
                        ),
                      ],
                      if (discardReasonLabel != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          discardReasonLabel,
                          key: const Key('detail_discard_reason'),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: textColor,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // Task 10.7: Shortcut "Tambah Lagi" (Add Again) for consumed/discarded products
          FilledButton.icon(
            key: const Key('add_again_button'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              final savedTemplate = await context
                  .read<ProductDetailCubit>()
                  .saveCurrentProductAsTemplate(showFeedback: false);
              final template =
                  savedTemplate ??
                  ProductTemplate(
                    id: 'temp_${product.id}',
                    name: product.name,
                    brand: product.brand,
                    categoryId: product.categoryId,
                    imagePath: product.imagePath,
                    unit: product.unit,
                    storageLocation: product.storageLocation,
                    paoValue: product.paoValue,
                    paoUnit: product.paoValue != null ? product.paoUnit : null,
                    createdAt: DateTime.now(),
                    updatedAt: DateTime.now(),
                  );
              if (context.mounted) {
                await context.push(AppRouter.addProduct, extra: template);
              }
            },
            icon: Icon(
              isApple ? CupertinoIcons.arrow_clockwise : Icons.replay_outlined,
              size: 18,
            ),
            label: const Text(
              'Tambah Lagi',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      );
    }

    return Column(
      key: const Key('lifecycle_actions_section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Aksi Siklus Hidup',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: isDark ? AppColors.mutedTextDark : AppColors.mutedTextLight,
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: 8),
        if (product.isStored) ...[
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('mark_as_opened_button'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => _showMarkOpenedDialog(context, product),
              icon: Icon(
                isApple ? CupertinoIcons.lock_open : Icons.lock_open_outlined,
                size: 18,
              ),
              label: const Text(
                'Tandai Dibuka',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (product.quantity != null && product.quantity! > 0) ...[
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const Key('decrease_quantity_button'),
              style: OutlinedButton.styleFrom(
                backgroundColor: isDark
                    ? AppColors.surfaceDark
                    : AppColors.surfaceLight,
                foregroundColor: isDark
                    ? AppColors.lightBlue
                    : AppColors.primaryBlue,
                side: BorderSide(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                  width: 1,
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => _showDecreaseQuantityDialog(context, product),
              icon: Icon(
                isApple
                    ? CupertinoIcons.minus_circle
                    : Icons.remove_circle_outline,
                size: 18,
              ),
              label: Text(
                'Kurangi Jumlah (Sisa: ${DecreaseProductQuantity.formatQuantity(product.quantity!)}${product.unit != null && product.unit!.isNotEmpty ? " ${product.unit}" : ""})',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('mark_as_consumed_button'),
                style: OutlinedButton.styleFrom(
                  backgroundColor: isDark
                      ? AppColors.surfaceDark
                      : AppColors.surfaceLight,
                  foregroundColor: isDark
                      ? const Color(0xFF6EE7B7)
                      : const Color(0xFF065F46),
                  side: BorderSide(
                    color: isDark
                        ? const Color(0xFF065F46)
                        : const Color(0xFFA7F3D0),
                    width: 1,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () => _confirmMarkConsumed(context, product),
                icon: Icon(
                  isApple
                      ? CupertinoIcons.check_mark_circled
                      : Icons.check_circle_outline,
                  size: 18,
                ),
                label: const Text(
                  'Tandai Habis',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('mark_as_discarded_button'),
                style: OutlinedButton.styleFrom(
                  backgroundColor: isDark
                      ? AppColors.surfaceDark
                      : AppColors.surfaceLight,
                  foregroundColor: isDark
                      ? const Color(0xFFFCA5A5)
                      : const Color(0xFFB91C1C),
                  side: BorderSide(
                    color: isDark
                        ? const Color(0xFF991B1B)
                        : const Color(0xFFFCA5A5),
                    width: 1,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () => _confirmMarkDiscarded(context, product),
                icon: Icon(
                  isApple
                      ? CupertinoIcons.xmark_circle
                      : Icons.delete_sweep_outlined,
                  size: 18,
                ),
                label: const Text(
                  'Buang Produk',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildInfoChip({
    required BuildContext context,
    required IconData icon,
    required String label,
    required Color color,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isDark ? AppColors.subtleDark : AppColors.subtleLight,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDark ? AppColors.offWhite : const Color(0xFF374151),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateStatusBanner({
    required BuildContext context,
    required Product product,
    required RelevantDateInfo relevantInfo,
    required ProductDateStatus status,
    required String label,
    required String dateText,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final Color bgColor;
    final Color borderColor;
    final Color dotColor;
    final Color textColor;

    if (status.isUrgent) {
      bgColor = isDark ? const Color(0xFF2D1A1E) : const Color(0xFFFEF2F2);
      borderColor = isDark ? const Color(0xFF991B1B) : const Color(0xFFFCA5A5);
      dotColor = AppColors.expired;
      textColor = isDark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C);
    } else if (status.isSoon) {
      bgColor = isDark ? const Color(0xFF2D2417) : const Color(0xFFFFFBEB);
      borderColor = isDark ? const Color(0xFF92400E) : const Color(0xFFFCD34D);
      dotColor = AppColors.expiringSoon;
      textColor = isDark ? const Color(0xFFFDE68A) : const Color(0xFF92400E);
    } else {
      bgColor = isDark ? AppColors.subtleDark : AppColors.subtleLight;
      borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
      dotColor = AppColors.primaryBlue;
      textColor = isDark ? AppColors.offWhite : AppColors.darkCharcoal;
    }

    return Container(
      key: const Key('product_detail_status_banner'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Tanggal relevan terdekat: $dateText',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark
                            ? AppColors.mutedTextDark
                            : AppColors.mutedTextLight,
                      ),
                    ),
                  ],
                ),
              ),
              if (status.needsAttention)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.surfaceDark
                        : AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: borderColor, width: 1),
                  ),
                  child: Text(
                    status.badgeLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                ),
            ],
          ),
          ProductCountdownBar(
            product: product,
            relevantInfo: relevantInfo,
            status: status,
            now: now,
          ),
        ],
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
    Widget? titleTrailing,
    Widget? extraWidget,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isDark ? AppColors.subtleDark : AppColors.subtleLight,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isDark ? AppColors.borderDark : AppColors.borderLight,
                width: 1,
              ),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? AppColors.mutedTextDark
                              : AppColors.mutedTextLight,
                        ),
                      ),
                    ),
                    ?titleTrailing,
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark
                        ? AppColors.mutedTextDark
                        : AppColors.mutedTextLight,
                  ),
                ),
                ?extraWidget,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DecreaseQuantityDialog extends StatefulWidget {
  final double currentQty;
  final String? unit;

  const _DecreaseQuantityDialog({required this.currentQty, this.unit});

  @override
  State<_DecreaseQuantityDialog> createState() =>
      _DecreaseQuantityDialogState();
}

class _DecreaseQuantityDialogState extends State<_DecreaseQuantityDialog> {
  late final TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.currentQty >= 1
          ? '1'
          : DecreaseProductQuantity.formatQuantity(widget.currentQty),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final unitSuffix = (widget.unit != null && widget.unit!.trim().isNotEmpty)
        ? ' ${widget.unit!.trim()}'
        : '';

    return AlertDialog(
      title: const Text('Kurangi Jumlah'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sisa stok saat ini: ${DecreaseProductQuantity.formatQuantity(widget.currentQty)}$unitSuffix',
            style: TextStyle(
              fontSize: 13,
              color: isDark
                  ? AppColors.mutedTextDark
                  : AppColors.mutedTextLight,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('decrease_quantity_input'),
            controller: _controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Jumlah digunakan$unitSuffix',
              errorText: _errorText,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onChanged: (_) {
              if (_errorText != null) {
                setState(() => _errorText = null);
              }
            },
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              if (widget.currentQty >= 0.5 && widget.currentQty != 0.5)
                ActionChip(
                  visualDensity: VisualDensity.compact,
                  label: const Text('0.5'),
                  onPressed: () {
                    _controller.text = '0.5';
                    setState(() => _errorText = null);
                  },
                ),
              if (widget.currentQty >= 1)
                ActionChip(
                  visualDensity: VisualDensity.compact,
                  label: const Text('1'),
                  onPressed: () {
                    _controller.text = '1';
                    setState(() => _errorText = null);
                  },
                ),
              ActionChip(
                visualDensity: VisualDensity.compact,
                label: const Text('Semua'),
                onPressed: () {
                  _controller.text = DecreaseProductQuantity.formatQuantity(
                    widget.currentQty,
                  );
                  setState(() => _errorText = null);
                },
              ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('confirm_decrease_quantity_button'),
          onPressed: () {
            final parsed = double.tryParse(
              _controller.text.trim().replaceAll(',', '.'),
            );
            if (parsed == null || parsed <= 0) {
              setState(() => _errorText = 'Masukkan angka lebih dari 0');
              return;
            }
            if (parsed > widget.currentQty) {
              setState(() => _errorText = 'Melebihi sisa stok saat ini');
              return;
            }
            Navigator.of(context).pop(parsed);
          },
          child: const Text('Kurangi'),
        ),
      ],
    );
  }
}
