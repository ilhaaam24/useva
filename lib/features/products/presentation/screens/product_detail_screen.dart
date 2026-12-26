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
import '../../../../core/widgets/ios_surface.dart';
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
      title: 'Delete Product',
      content:
          'Are you sure you want to delete "${product.name}"? This action cannot be undone.',
      confirmLabel: 'Delete',
      cancelLabel: 'Cancel',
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
              title: const Text('Mark Product as Opened'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Select the date "${product.name}" was first opened. The PAO deadline will be calculated automatically.',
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
                            'Change',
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
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  key: const Key('confirm_mark_opened_button'),
                  onPressed: () => Navigator.of(dialogCtx).pop(selectedDate),
                  child: const Text('Mark as Opened'),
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
              title: const Text('Mark Product as Consumed'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mark "${product.name}" as consumed? It will be moved to History.',
                  ),
                  const SizedBox(height: 10),
                  CheckboxListTile(
                    key: const Key('add_to_shopping_list_checkbox'),
                    value: addToShopping,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    dense: true,
                    title: const Text(
                      'Add to Shopping List?',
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
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(true),
                  child: const Text('Mark as Consumed'),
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
              title: const Text('Discard Product'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mark "${product.name}" as discarded? It will be moved to History.',
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Reason for discarding (optional):',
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
                        'Add to Shopping List?',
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
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => Navigator.of(dialogCtx).pop(true),
                  child: const Text('Discard Product'),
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
                content: Text('Product "${state.productName}" deleted'),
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
                title: const Text('Product Details'),
              ),
              body: const Center(
                child: Text('Product not found or has been deleted.'),
              ),
            );
          }

          if (state is ProductDetailError) {
            return Scaffold(
              appBar: AppBar(
                centerTitle: isApple,
                title: const Text('Product Details'),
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
                title: const Text(
                  'Product Details',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
                actions: [
                  IosHeaderAction(
                    tooltip: 'Edit Product',
                    icon: isApple ? CupertinoIcons.pencil : Icons.edit_outlined,
                    onPressed: () {
                      context.push(AppRouter.editProductPath(product.id));
                    },
                  ),
                  IosHeaderAction(
                    key: const Key('delete_product_button'),
                    tooltip: 'Delete Product',
                    icon: isApple ? CupertinoIcons.trash : Icons.delete_outline,
                    iconColor: AppColors.expired,
                    onPressed: () => _confirmDelete(context, product),
                  ),
                  const SizedBox(width: 12),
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
                              borderRadius: BorderRadius.circular(20),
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
                        height: 136,
                        width: double.infinity,
                        decoration: IosSurface.cardDecoration(
                          context,
                          radius: 18,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(18),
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
                                          'Unable to load image',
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
                    padding: const EdgeInsets.all(14),
                    decoration: IosSurface.cardDecoration(context, radius: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.subtleDark
                                    : AppColors.subtleLight,
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: Icon(
                                _getCategoryIcon(context, category?.icon),
                                color: catColor,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    product.name,
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.3,
                                      color: isDark
                                          ? AppColors.offWhite
                                          : AppColors.inkLight,
                                    ),
                                  ),
                                  if (product.brand != null &&
                                      product.brand!.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      product.brand!,
                                      style: TextStyle(
                                        fontSize: 13.5,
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
                        const SizedBox(height: 11),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _buildInfoChip(
                              context: context,
                              icon: _getCategoryIcon(context, category?.icon),
                              label: category?.name ?? 'Other Category',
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
                  IosSurface.sectionLabel(
                    context,
                    'Expiry & PAO Tracking',
                  ),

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

                  // Consolidated EXP, PAO, and Opened Date card
                  Container(
                    decoration: IosSurface.cardDecoration(context, radius: 20),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        _buildGroupedDetailRow(
                          context: context,
                          icon: isApple
                              ? CupertinoIcons.calendar_badge_minus
                              : Icons.event_busy_outlined,
                          iconColor: isDark
                              ? AppColors.lightBlue
                              : AppColors.primaryBlue,
                          title: 'Expiry Date (EXP)',
                          value: product.expiryDate != null
                              ? dateFormatter.format(product.expiryDate!)
                              : 'Not set',
                        ),
                        Divider(
                          height: 0.5,
                          thickness: 0.5,
                          indent: 52,
                          color: isDark
                              ? AppColors.borderDark
                              : AppColors.borderLight,
                        ),
                        _buildGroupedDetailRow(
                          context: context,
                          icon: isApple
                              ? CupertinoIcons.timer
                              : Icons.timelapse_outlined,
                          iconColor: AppColors.skincareAndBeauty,
                          title: 'Period After Opening (PAO)',
                          titleTrailing: const PaoInfoButton(),
                          value: product.paoValue != null
                              ? '${product.paoValue} ${product.paoUnit?.displayName ?? "Months"}'
                              : 'No PAO limit',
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
                                    borderRadius: BorderRadius.circular(10),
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
                                          'Estimated PAO end: ${dateFormatter.format(paoEndDate)}',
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
                                          'Mark as opened to start tracking PAO.',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w500,
                                            color: isDark
                                                ? AppColors.lightBlue
                                                : AppColors.primaryBlue,
                                          ),
                                        ),
                                      )
                                    : null),
                        ),
                        Divider(
                          height: 0.5,
                          thickness: 0.5,
                          indent: 52,
                          color: isDark
                              ? AppColors.borderDark
                              : AppColors.borderLight,
                        ),
                        _buildGroupedDetailRow(
                          context: context,
                          icon: isApple
                              ? CupertinoIcons.lock_open
                              : Icons.lock_open_outlined,
                          iconColor: isDark
                              ? AppColors.mutedTextDark
                              : AppColors.mutedTextLight,
                          title: 'Date Opened',
                          value: product.openedDate != null
                              ? dateFormatter.format(product.openedDate!)
                              : 'Not opened yet',
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // --- Section: Penyimpanan & Jumlah ---
                  IosSurface.sectionLabel(context, 'Storage & Quantity'),
                  Container(
                    decoration: IosSurface.cardDecoration(context, radius: 20),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        ListTile(
                          dense: true,
                          minLeadingWidth: 24,
                          horizontalTitleGap: 14,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 2,
                          ),
                          leading: SizedBox(
                            width: 24,
                            height: 24,
                            child: Icon(
                              isApple
                                  ? CupertinoIcons.number
                                  : Icons.numbers_outlined,
                              size: 19,
                              color: isDark
                                  ? AppColors.mutedTextDark
                                  : AppColors.mutedTextLight,
                            ),
                          ),
                          title: const Text('Stock Quantity'),
                          trailing: Text(
                            key: const Key('product_detail_quantity_value'),
                            product.quantity != null
                                ? '${DecreaseProductQuantity.formatQuantity(product.quantity!)}${product.unit != null && product.unit!.isNotEmpty ? " ${product.unit}" : ""}'
                                : '-',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        Divider(
                          height: 0.5,
                          thickness: 0.5,
                          indent: 52,
                          color: isDark
                              ? AppColors.borderDark
                              : AppColors.borderLight,
                        ),
                        ListTile(
                          dense: true,
                          minLeadingWidth: 24,
                          horizontalTitleGap: 14,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 2,
                          ),
                          leading: SizedBox(
                            width: 24,
                            height: 24,
                            child: Icon(
                              isApple
                                  ? CupertinoIcons.location
                                  : Icons.place_outlined,
                              size: 19,
                              color: isDark
                                  ? AppColors.mutedTextDark
                                  : AppColors.mutedTextLight,
                            ),
                          ),
                          title: const Text('Storage Location'),
                          trailing: Text(
                            product.storageLocation ?? 'Not set',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // --- Section: Riwayat Pembelian & Catatan ---
                  IosSurface.sectionLabel(
                    context,
                    'Purchase Info & Notes',
                  ),
                  Container(
                    decoration: IosSurface.cardDecoration(context, radius: 20),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        ListTile(
                          dense: true,
                          minLeadingWidth: 24,
                          horizontalTitleGap: 14,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 2,
                          ),
                          leading: SizedBox(
                            width: 24,
                            height: 24,
                            child: Icon(
                              isApple
                                  ? CupertinoIcons.calendar
                                  : Icons.calendar_today_outlined,
                              size: 19,
                              color: isDark
                                  ? AppColors.mutedTextDark
                                  : AppColors.mutedTextLight,
                            ),
                          ),
                          title: const Text('Purchase Date'),
                          trailing: Text(
                            product.purchaseDate != null
                                ? dateFormatter.format(product.purchaseDate!)
                                : '-',
                          ),
                        ),
                        Divider(
                          height: 0.5,
                          thickness: 0.5,
                          indent: 52,
                          color: isDark
                              ? AppColors.borderDark
                              : AppColors.borderLight,
                        ),
                        ListTile(
                          dense: true,
                          minLeadingWidth: 24,
                          horizontalTitleGap: 14,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 2,
                          ),
                          leading: SizedBox(
                            width: 24,
                            height: 24,
                            child: Icon(
                              isApple
                                  ? CupertinoIcons.money_dollar
                                  : Icons.attach_money_outlined,
                              size: 19,
                              color: isDark
                                  ? AppColors.mutedTextDark
                                  : AppColors.mutedTextLight,
                            ),
                          ),
                          title: const Text('Purchase Price'),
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
                            height: 0.5,
                            thickness: 0.5,
                            indent: 52,
                            color: isDark
                                ? AppColors.borderDark
                                : AppColors.borderLight,
                          ),
                          ListTile(
                            dense: true,
                            minLeadingWidth: 24,
                            horizontalTitleGap: 14,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 4,
                            ),
                            leading: SizedBox(
                              width: 24,
                              height: 24,
                              child: Icon(
                                isApple
                                    ? CupertinoIcons.doc_text
                                    : Icons.notes_outlined,
                                size: 19,
                                color: isDark
                                    ? AppColors.mutedTextDark
                                    : AppColors.mutedTextLight,
                              ),
                            ),
                            title: const Text('Notes'),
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
                  IosSurface.sectionLabel(context, 'Lifecycle History'),
                  LifecycleTimelineWidget(
                    product: product,
                    events: state.events,
                  ),

                  const SizedBox(height: 24),

                  // --- Section: Duplicate / New Batch ---
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      key: const Key('duplicate_product_button'),
                      style: FilledButton.styleFrom(
                        backgroundColor: isDark
                            ? AppColors.surfaceDark
                            : AppColors.surfaceLight,
                        foregroundColor: isDark
                            ? AppColors.offWhite
                            : AppColors.darkCharcoal,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () {
                        context.push(AppRouter.addProduct, extra: product);
                      },
                      icon: Icon(
                        isApple
                            ? CupertinoIcons.doc_on_doc
                            : Icons.copy_all_outlined,
                        size: 18,
                      ),
                      label: const Text(
                        'Duplicate / Add New Batch',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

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
                        shape: const StadiumBorder(),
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
                        'Save as Template',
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
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () => _confirmDelete(context, product),
                      icon: Icon(
                        isApple ? CupertinoIcons.trash : Icons.delete_outline,
                        size: 18,
                      ),
                      label: const Text(
                        'Delete Product',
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
          ? 'Discard reason: ${product.discardReason!.displayName}'
          : null;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            key: const Key('lifecycle_completed_banner'),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(16),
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
                            ? 'Marked as Consumed on ${dateFormatter.format(completedDate)}'
                            : 'Marked as Discarded on ${dateFormatter.format(completedDate)}',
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
              shape: const StadiumBorder(),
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
              'Add Again',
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
        IosSurface.sectionLabel(context, 'Lifecycle Actions'),
        if (product.isStored) ...[
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('mark_as_opened_button'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: const StadiumBorder(),
              ),
              onPressed: () => _showMarkOpenedDialog(context, product),
              icon: Icon(
                isApple ? CupertinoIcons.lock_open : Icons.lock_open_outlined,
                size: 18,
              ),
              label: const Text(
                'Mark as Opened',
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
                shape: const StadiumBorder(),
              ),
              onPressed: () => _showDecreaseQuantityDialog(context, product),
              icon: Icon(
                isApple
                    ? CupertinoIcons.minus_circle
                    : Icons.remove_circle_outline,
                size: 18,
              ),
              label: Text(
                'Decrease Quantity (Left: ${DecreaseProductQuantity.formatQuantity(product.quantity!)}${product.unit != null && product.unit!.isNotEmpty ? " ${product.unit}" : ""})',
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
                  shape: const StadiumBorder(),
                ),
                onPressed: () => _confirmMarkConsumed(context, product),
                icon: Icon(
                  isApple
                      ? CupertinoIcons.check_mark_circled
                      : Icons.check_circle_outline,
                  size: 18,
                ),
                label: const Text(
                  'Mark as Consumed',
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
                  shape: const StadiumBorder(),
                ),
                onPressed: () => _confirmMarkDiscarded(context, product),
                icon: Icon(
                  isApple
                      ? CupertinoIcons.xmark_circle
                      : Icons.delete_sweep_outlined,
                  size: 18,
                ),
                label: const Text(
                  'Discard Product',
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
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: isDark ? AppColors.subtleDark : AppColors.subtleLight,
        borderRadius: BorderRadius.circular(999),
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
              color: isDark ? AppColors.offWhite : AppColors.inkLight,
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
    final Color dotColor;
    final Color textColor;

    if (status.isUrgent) {
      bgColor = isDark ? const Color(0xFF2D1A1E) : const Color(0xFFFEF2F2);
      dotColor = AppColors.expired;
      textColor = isDark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C);
    } else if (status.isSoon) {
      bgColor = isDark ? const Color(0xFF2D2417) : const Color(0xFFFFFBEB);
      dotColor = AppColors.expiringSoon;
      textColor = isDark ? const Color(0xFFFDE68A) : const Color(0xFF92400E);
    } else {
      bgColor = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
      dotColor = AppColors.primaryBlue;
      textColor = isDark ? AppColors.offWhite : AppColors.darkCharcoal;
    }

    return Container(
      key: const Key('product_detail_status_banner'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      decoration: IosSurface.cardDecoration(
        context,
        radius: 20,
        color: bgColor,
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
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      dateText,
                      style: TextStyle(
                        fontSize: 11.5,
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
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.surfaceDark
                        : AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(8),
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

  Widget _buildGroupedDetailRow({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
    Widget? titleTrailing,
    Widget? extraWidget,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: SizedBox(
              width: 24,
              height: 24,
              child: Icon(icon, size: 19, color: iconColor),
            ),
          ),
          const SizedBox(width: 14),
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
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.offWhite : AppColors.darkCharcoal,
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
      title: const Text('Decrease Quantity'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Current stock: ${DecreaseProductQuantity.formatQuantity(widget.currentQty)}$unitSuffix',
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
              labelText: 'Amount used$unitSuffix',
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
                label: const Text('All'),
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
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('confirm_decrease_quantity_button'),
          onPressed: () {
            final parsed = double.tryParse(
              _controller.text.trim().replaceAll(',', '.'),
            );
            if (parsed == null || parsed <= 0) {
              setState(() => _errorText = 'Enter a number greater than 0');
              return;
            }
            if (parsed > widget.currentQty) {
              setState(() => _errorText = 'Exceeds current remaining stock');
              return;
            }
            Navigator.of(context).pop(parsed);
          },
          child: const Text('Decrease'),
        ),
      ],
    );
  }
}
