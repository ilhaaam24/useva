import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/platform_adaptive.dart';
import '../../../categories/domain/entities/category.dart';
import '../bloc/dashboard_cubit.dart';
import '../bloc/dashboard_state.dart';
import '../widgets/dashboard_attention_section.dart';
import '../widgets/dashboard_recent_section.dart';
import '../widgets/dashboard_summary_card.dart';
import '../widgets/dashboard_upcoming_section.dart';

class DashboardScreen extends StatelessWidget {
  final DateTime? now;

  const DashboardScreen({super.key, this.now});

  @override
  Widget build(BuildContext context) {
    final isApple = PlatformAdaptive.isIOS(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocProvider(
      create: (_) => sl<DashboardCubit>()..loadDashboard(now: now),
      child: Scaffold(
        appBar: AppBar(
          centerTitle: isApple,
          title: const Text(
            'Useva',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            IconButton(
              key: const Key('dashboard_calendar_button'),
              tooltip: 'Kalender EXP & PAO',
              onPressed: () => context.push(AppRouter.calendar),
              icon: Icon(
                isApple
                    ? CupertinoIcons.calendar
                    : Icons.calendar_month_outlined,
                size: 22,
              ),
            ),
            if (isApple)
              CupertinoButton(
                key: const Key('dashboard_add_button'),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                onPressed: () => context.push(AppRouter.addProduct),
                child: const Icon(CupertinoIcons.plus, size: 22),
              ),
          ],
        ),
        floatingActionButton: isApple
            ? null
            : FloatingActionButton.extended(
                key: const Key('dashboard_add_button'),
                heroTag: 'dashboard_add_fab',
                onPressed: () => context.push(AppRouter.addProduct),
                icon: const Icon(Icons.add),
                label: const Text('Tambah Produk'),
              ),
        body: BlocBuilder<DashboardCubit, DashboardState>(
          builder: (context, state) {
            if (state is DashboardLoading) {
              return const Center(
                child: CircularProgressIndicator.adaptive(),
              );
            }

            if (state is DashboardError) {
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
                        'Gagal memuat dashboard',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        state.message,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: isDark
                              ? AppColors.mutedTextDark
                              : AppColors.mutedTextLight,
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: () => context
                            .read<DashboardCubit>()
                            .loadDashboard(now: now),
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

            if (state is DashboardEmpty) {
              return _buildEmptyState(context, isApple: isApple, isDark: isDark);
            }

            if (state is DashboardLoaded) {
              final categoriesMap = <String, Category>{
                for (final cat in state.categories) cat.id: cat,
              };
              final disableAnimations = MediaQuery.disableAnimationsOf(context);
              final switchDuration = disableAnimations
                  ? Duration.zero
                  : const Duration(milliseconds: 220);

              return RefreshIndicator.adaptive(
                onRefresh: () =>
                    context.read<DashboardCubit>().loadDashboard(now: now),
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    12,
                    16,
                    isApple ? 104 : 96,
                  ),
                  children: [
                    // Interactive Summary Card with Freshness Bar & Tappable Filters
                    DashboardSummaryCard(
                      summary: state.summary,
                      selectedFilter: state.selectedMetricFilter,
                      onFilterSelected: (filter) => context
                          .read<DashboardCubit>()
                          .selectMetricFilter(filter),
                    ),

                    // Category Filter Chips (Task 5.9)
                    if (state.categories.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      _buildCategoryFilterChips(
                        context,
                        categories: state.categories,
                        selectedCategoryId: state.selectedCategoryId,
                        isDark: isDark,
                      ),
                    ],

                    // Active Metric Filter Strip (only shown when a metric pill/tile is active)
                    if (state.isMetricFilterActive) ...[
                      const SizedBox(height: 10),
                      _buildActiveMetricFilterStrip(
                        context,
                        filter: state.selectedMetricFilter,
                        isApple: isApple,
                        isDark: isDark,
                      ),
                    ],

                    const SizedBox(height: 16),

                    // Smooth AnimatedSwitcher when toggling categories or metric filters
                    AnimatedSwitcher(
                      duration: switchDuration,
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      layoutBuilder: (currentChild, previousChildren) {
                        return Stack(
                          alignment: Alignment.topCenter,
                          children: [
                            ...previousChildren,
                            ?currentChild,
                          ],
                        );
                      },
                      child: KeyedSubtree(
                        key: ValueKey(
                          '${state.selectedCategoryId ?? "all"}_${state.selectedMetricFilter.name}',
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (!state.hasAnyVisibleProducts &&
                                (state.isCategoryFilterActive ||
                                    state.isMetricFilterActive))
                              _buildFilteredEmptyState(
                                context,
                                state: state,
                                isDark: isDark,
                              )
                            else ...[
                              // Attention Section: Overdue & Today (Task 5.5)
                              if (state.attentionProducts.isNotEmpty) ...[
                                DashboardAttentionSection(
                                  items: state.attentionProducts,
                                  categoriesMap: categoriesMap,
                                  onProductTap: (id) => context
                                      .push(AppRouter.productDetailPath(id)),
                                ),
                                const SizedBox(height: 16),
                              ],

                              // Upcoming Section: Within 7 days (Task 5.6)
                              if (state.upcomingProducts.isNotEmpty) ...[
                                DashboardUpcomingSection(
                                  items: state.upcomingProducts,
                                  categoriesMap: categoriesMap,
                                  onProductTap: (id) => context
                                      .push(AppRouter.productDetailPath(id)),
                                ),
                                const SizedBox(height: 16),
                              ],

                              // Calm status strip when no products need immediate attention
                              if (!state.hasAttentionOrUpcoming) ...[
                                _buildAllClearBanner(
                                  context,
                                  isApple: isApple,
                                  isDark: isDark,
                                ),
                                const SizedBox(height: 16),
                              ],

                              // Recent Products Section (Task 5.7)
                              if (state.recentProducts.isNotEmpty) ...[
                                DashboardRecentSection(
                                  items: state.recentProducts,
                                  categoriesMap: categoriesMap,
                                  onProductTap: (id) => context
                                      .push(AppRouter.productDetailPath(id)),
                                ),
                                const SizedBox(height: 14),
                              ],

                              // Safety Disclaimer (Sprint 9 Task 9.4 & PRD 5.4)
                              _buildSafetyDisclaimer(
                                context,
                                isApple: isApple,
                                isDark: isDark,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  Widget _buildEmptyState(
    BuildContext context, {
    required bool isApple,
    required bool isDark,
  }) {
    return Center(
      key: const Key('dashboard_empty_state'),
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
                    ? CupertinoIcons.sparkles
                    : Icons.inventory_2_outlined,
                size: 48,
                color: isDark ? AppColors.lightBlue : AppColors.primaryBlue,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Belum Ada Produk Aktif',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Tambahkan produk pertama Anda untuk memantau tanggal EXP, PAO, dan prioritas pemakaian.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: isDark
                    ? AppColors.mutedTextDark
                    : AppColors.mutedTextLight,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const Key('dashboard_empty_add_button'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => context.push(AppRouter.addProduct),
              icon: Icon(isApple ? CupertinoIcons.plus : Icons.add),
              label: const Text(
                'Tambah Produk Pertama',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryFilterChips(
    BuildContext context, {
    required List<Category> categories,
    required String? selectedCategoryId,
    required bool isDark,
  }) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length + 1,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, idx) {
          final isAll = idx == 0;
          final category = isAll ? null : categories[idx - 1];
          final isSelected = isAll
              ? selectedCategoryId == null
              : selectedCategoryId == category!.id;

          return ChoiceChip(
            label: Text(isAll ? 'Semua' : category!.name),
            selected: isSelected,
            showCheckmark: false,
            backgroundColor:
                isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
            selectedColor:
                isDark ? AppColors.primaryBlue : AppColors.darkCharcoal,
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
            onSelected: (_) {
              context.read<DashboardCubit>().selectCategory(
                    isAll ? null : (isSelected ? null : category!.id),
                  );
            },
          );
        },
      ),
    );
  }

  Widget _buildAllClearBanner(
    BuildContext context, {
    required bool isApple,
    required bool isDark,
  }) {
    return Container(
      key: const Key('dashboard_all_clear_banner'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
          width: 1,
        ),
      ),
      child: Row(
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
            child: Icon(
              isApple
                  ? CupertinoIcons.check_mark_circled
                  : Icons.check_circle_outline,
              size: 20,
              color: AppColors.safe,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tidak Ada Tanggal Mendesak',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color:
                        isDark ? AppColors.offWhite : AppColors.darkCharcoal,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Belum ada produk yang melewati batas atau berakhir dalam 7 hari ke depan.',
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
        ],
      ),
    );
  }

  Widget _buildSafetyDisclaimer(
    BuildContext context, {
    required bool isApple,
    required bool isDark,
  }) {
    return Container(
      key: const Key('dashboard_safety_disclaimer'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.subtleDark : AppColors.subtleLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              isApple ? CupertinoIcons.info_circle : Icons.info_outline,
              size: 16,
              color: isDark
                  ? AppColors.mutedTextDark
                  : AppColors.mutedTextLight,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Use First adalah pengingat, bukan pernyataan keamanan produk. Selalu periksa kondisi fisik produk dan ikuti petunjuk penyimpanan kemasan.',
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                color: isDark
                    ? AppColors.mutedTextDark
                    : AppColors.mutedTextLight,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveMetricFilterStrip(
    BuildContext context, {
    required DashboardMetricFilter filter,
    required bool isApple,
    required bool isDark,
  }) {
    return Container(
      key: const Key('dashboard_active_metric_filter_strip'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF172538) : const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isDark ? const Color(0xFF1D4ED8) : const Color(0xFF93C5FD),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isApple ? CupertinoIcons.slider_horizontal_3 : Icons.filter_alt_outlined,
            size: 16,
            color: isDark ? AppColors.lightBlue : AppColors.primaryBlue,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Menampilkan: ${filter.displayLabel}',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.offWhite : AppColors.darkCharcoal,
              ),
            ),
          ),
          InkWell(
            key: const Key('dashboard_clear_metric_filter_button'),
            borderRadius: BorderRadius.circular(6),
            onTap: () => context
                .read<DashboardCubit>()
                .selectMetricFilter(DashboardMetricFilter.all),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Text(
                'Reset',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.lightBlue : AppColors.primaryBlue,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilteredEmptyState(
    BuildContext context, {
    required DashboardLoaded state,
    required bool isDark,
  }) {
    final title = state.isMetricFilterActive
        ? 'Tidak ada produk untuk filter "${state.selectedMetricFilter.displayLabel}"'
        : 'Tidak ada produk pada kategori ini';

    return Container(
      key: const Key('dashboard_filtered_empty_state'),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: isDark ? AppColors.offWhite : AppColors.darkCharcoal,
            ),
          ),
          const SizedBox(height: 6),
          TextButton(
            onPressed: () => context.read<DashboardCubit>().clearFilters(),
            child: const Text('Reset Filter'),
          ),
        ],
      ),
    );
  }
}
