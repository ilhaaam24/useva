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
import '../../../categories/domain/entities/category.dart';
import '../../../products/domain/entities/product.dart';
import '../../../products/domain/services/consumption_duration_service.dart';
import '../bloc/history_cubit.dart';
import '../bloc/history_state.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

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

  @override
  Widget build(BuildContext context) {
    final isApple = PlatformAdaptive.isIOS(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dateFormatter = DateFormat('dd MMM yyyy');

    return BlocProvider(
      create: (_) => sl<HistoryCubit>()..loadHistory(),
      child: Scaffold(
        appBar: AppBar(
          centerTitle: isApple,
          title: const Text('History'),
        ),
        body: BlocBuilder<HistoryCubit, HistoryState>(
          builder: (context, state) {
            if (state is HistoryLoading) {
              return const Center(
                child: CircularProgressIndicator.adaptive(),
              );
            }

            if (state is HistoryError) {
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
                      Text(state.message, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () =>
                            context.read<HistoryCubit>().loadHistory(),
                        child: const Text('Muat Ulang'),
                      ),
                    ],
                  ),
                ),
              );
            }

            if (state is HistoryEmpty) {
              return Center(
                key: const Key('history_empty_state'),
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
                              ? CupertinoIcons.clock
                              : Icons.history_outlined,
                          size: 48,
                          color: isDark
                              ? AppColors.mutedTextDark
                              : AppColors.mutedTextLight,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Belum Ada Riwayat Produk',
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Produk yang Anda tandai sebagai habis (Consumed) atau dibuang (Discarded) akan tercatat di sini.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: isDark
                              ? AppColors.mutedTextDark
                              : AppColors.mutedTextLight,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            if (state is HistoryLoaded) {
              return Column(
                children: [
                  // Segment Filter Bar: Semua / Consumed / Discarded
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                    child: Row(
                      children: [
                        _buildSegmentChip(
                          context,
                          label: 'Semua (${state.allHistoryProducts.length})',
                          isSelected: state.filterStatus == null,
                          isDark: isDark,
                          onTap: () =>
                              context.read<HistoryCubit>().setFilter(null),
                        ),
                        const SizedBox(width: 8),
                        _buildSegmentChip(
                          context,
                          label: 'Consumed (${state.consumedCount})',
                          isSelected:
                              state.filterStatus == LifecycleStatus.consumed,
                          isDark: isDark,
                          onTap: () => context
                              .read<HistoryCubit>()
                              .setFilter(LifecycleStatus.consumed),
                        ),
                        const SizedBox(width: 8),
                        _buildSegmentChip(
                          context,
                          label: 'Discarded (${state.discardedCount})',
                          isSelected:
                              state.filterStatus == LifecycleStatus.discarded,
                          isDark: isDark,
                          onTap: () => context
                              .read<HistoryCubit>()
                              .setFilter(LifecycleStatus.discarded),
                        ),
                      ],
                    ),
                  ),

                  Expanded(
                    child: state.filteredProducts.isEmpty
                        ? Center(
                            child: Text(
                              'Tidak ada produk pada filter ini.',
                              style: TextStyle(
                                fontSize: 14,
                                color: isDark
                                    ? AppColors.mutedTextDark
                                    : AppColors.mutedTextLight,
                              ),
                            ),
                          )
                        : RefreshIndicator.adaptive(
                            onRefresh: () =>
                                context.read<HistoryCubit>().loadHistory(),
                            child: ListView.builder(
                              padding: EdgeInsets.fromLTRB(
                                16,
                                4,
                                16,
                                isApple ? 96 : 88,
                              ),
                              itemCount: state.filteredProducts.length,
                              itemBuilder: (context, index) {
                                final product = state.filteredProducts[index];
                                final category =
                                    state.categoriesMap[product.categoryId];
                                return _buildHistoryRow(
                                  context,
                                  product: product,
                                  category: category,
                                  dateFormatter: dateFormatter,
                                  isApple: isApple,
                                  isDark: isDark,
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

  Widget _buildSegmentChip(
    BuildContext context, {
    required String label,
    required bool isSelected,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected
                ? (isDark ? AppColors.primaryBlue : AppColors.darkCharcoal)
                : (isDark ? AppColors.surfaceDark : AppColors.surfaceLight),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected
                  ? (isDark ? AppColors.primaryBlue : AppColors.darkCharcoal)
                  : (isDark ? AppColors.borderDark : AppColors.borderLight),
              width: 1,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              color: isSelected
                  ? Colors.white
                  : (isDark ? AppColors.offWhite : const Color(0xFF4B5563)),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }

  Widget _buildHistoryRow(
    BuildContext context, {
    required Product product,
    required Category? category,
    required DateFormat dateFormatter,
    required bool isApple,
    required bool isDark,
  }) {
    final isConsumed = product.lifecycleStatus == LifecycleStatus.consumed;
    final completedDate =
        isConsumed ? (product.consumedAt ?? product.updatedAt) : (product.discardedAt ?? product.updatedAt);
    final durationService = sl.isRegistered<ConsumptionDurationService>()
        ? sl<ConsumptionDurationService>()
        : const ConsumptionDurationService();
    final usageDurationLabel =
        isConsumed ? durationService.formatUsageLabel(product) : null;
    final discardReasonLabel = !isConsumed && product.discardReason != null
        ? 'Alasan: ${product.discardReason!.displayName}'
        : null;
    final catColor = _getCategoryColor(product.categoryId);
    final hasImage = product.imagePath != null && product.imagePath!.isNotEmpty;

    final badgeBg = isConsumed
        ? (isDark ? const Color(0xFF142921) : const Color(0xFFECFDF5))
        : (isDark ? const Color(0xFF2D1A1E) : const Color(0xFFFEF2F2));
    final badgeBorder = isConsumed
        ? (isDark ? const Color(0xFF065F46) : const Color(0xFFA7F3D0))
        : (isDark ? const Color(0xFF991B1B) : const Color(0xFFFCA5A5));
    final badgeDot = isConsumed ? AppColors.safe : AppColors.expired;
    final badgeText = isConsumed
        ? (isDark ? const Color(0xFF6EE7B7) : const Color(0xFF065F46))
        : (isDark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C));

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => context.push(AppRouter.productDetailPath(product.id)),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.subtleDark : AppColors.subtleLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color:
                          isDark ? AppColors.borderDark : AppColors.borderLight,
                      width: 1,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: hasImage
                        ? Image.file(
                            File(product.imagePath!),
                            width: 42,
                            height: 42,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Center(
                              child: Icon(
                                _getCategoryIcon(context, category?.icon),
                                color: catColor,
                                size: 20,
                              ),
                            ),
                          )
                        : Center(
                            child: Icon(
                              _getCategoryIcon(context, category?.icon),
                              color: catColor,
                              size: 20,
                            ),
                          ),
                  ),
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
                              product.name,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? AppColors.offWhite
                                    : AppColors.darkCharcoal,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: badgeBg,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: badgeBorder, width: 1),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: badgeDot,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  product.lifecycleStatus.displayName,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: badgeText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${category?.name ?? "Other"} · ${isConsumed ? "Habis" : "Dibuang"} pada ${dateFormatter.format(completedDate)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? AppColors.mutedTextDark
                              : AppColors.mutedTextLight,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (usageDurationLabel != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          usageDurationLabel,
                          key: Key('history_usage_duration_${product.id}'),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? const Color(0xFF6EE7B7)
                                : const Color(0xFF065F46),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      if (discardReasonLabel != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          discardReasonLabel,
                          key: Key('history_discard_reason_${product.id}'),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? const Color(0xFFFCA5A5)
                                : const Color(0xFFB91C1C),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                if (isApple) ...[
                  const SizedBox(width: 4),
                  Icon(
                    CupertinoIcons.chevron_right,
                    size: 14,
                    color: isDark
                        ? AppColors.mutedTextDark
                        : AppColors.mutedTextLight,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
