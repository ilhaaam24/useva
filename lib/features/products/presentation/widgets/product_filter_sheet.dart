import 'package:flutter/material.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/ios_surface.dart';
import '../bloc/product_filter_state.dart';

class ProductFilterResult {
  final ProductLifecycleFilter lifecycleFilter;
  final bool onlyNeedsAttention;
  final ProductSortOption sortOption;

  const ProductFilterResult({
    required this.lifecycleFilter,
    required this.onlyNeedsAttention,
    required this.sortOption,
  });
}

Future<ProductFilterResult?> showProductFilterSheet({
  required BuildContext context,
  required ProductFilterState initialState,
}) {
  return showModalBottomSheet<ProductFilterResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ProductFilterSheetContent(initialState: initialState),
  );
}

class _ProductFilterSheetContent extends StatefulWidget {
  final ProductFilterState initialState;

  const _ProductFilterSheetContent({required this.initialState});

  @override
  State<_ProductFilterSheetContent> createState() =>
      _ProductFilterSheetContentState();
}

class _ProductFilterSheetContentState
    extends State<_ProductFilterSheetContent> {
  late ProductLifecycleFilter _lifecycleFilter;
  late bool _onlyNeedsAttention;
  late ProductSortOption _sortOption;

  @override
  void initState() {
    super.initState();
    _lifecycleFilter = widget.initialState.lifecycleFilter;
    _onlyNeedsAttention = widget.initialState.onlyNeedsAttention;
    _sortOption = widget.initialState.sortOption;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? AppColors.surfaceDark : AppColors.offWhite;
    final cardColor = isDark ? AppColors.subtleDark : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final primaryText = isDark ? AppColors.offWhite : AppColors.inkLight;
    final mutedText =
        isDark ? AppColors.mutedTextDark : AppColors.mutedTextLight;

    return Container(
      key: const Key('product_filter_bottom_sheet'),
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).padding.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag Handle
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: borderColor,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Title Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Filter & Sort',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: primaryText,
                  ),
                ),
                TextButton(
                  key: const Key('filter_sheet_reset_button'),
                  onPressed: () {
                    setState(() {
                      _lifecycleFilter = ProductLifecycleFilter.allActive;
                      _onlyNeedsAttention = false;
                      _sortOption = ProductSortOption.newest;
                    });
                  },
                  child: const Text('Reset'),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Section 1: Sort Options (Task 8.6)
            IosSurface.sectionLabel(context, 'Sort By'),
            Container(
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(20),
              ),
              clipBehavior: Clip.antiAlias,
              child: Material(
                color: Colors.transparent,
                child: Column(
                  children: [
                    for (var i = 0; i < ProductSortOption.values.length; i++) ...[
                      if (i > 0)
                        Divider(
                          height: 0.5,
                          thickness: 0.5,
                          indent: 44,
                          color: borderColor,
                        ),
                      Builder(
                        builder: (_) {
                          final option = ProductSortOption.values[i];
                          final isSelected = _sortOption == option;
                          return InkWell(
                            key: Key('sort_option_${option.name}'),
                            onTap: () => setState(() => _sortOption = option),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 13,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    isSelected
                                        ? Icons.check_circle_rounded
                                        : Icons.radio_button_unchecked_rounded,
                                    size: 20,
                                    color: isSelected
                                        ? (isDark
                                            ? AppColors.lightBlue
                                            : AppColors.primaryBlue)
                                        : mutedText,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      option.displayName,
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: isSelected
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                        color: primaryText,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 18),

            // Section 2: Lifecycle Status Filter (Task 8.4) — iOS Pill Segmented Control
            IosSurface.sectionLabel(context, 'Lifecycle Status'),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF2C2C2E)
                    : const Color(0xFFE5E5EA),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                children: ProductLifecycleFilter.values.map((filter) {
                  final isSelected = _lifecycleFilter == filter;
                  return Expanded(
                    child: GestureDetector(
                      key: Key('lifecycle_filter_${filter.name}'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _lifecycleFilter = filter),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOutCubic,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? (isDark
                                  ? const Color(0xFF3A3A3C)
                                  : AppColors.surfaceLight)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: isSelected && !isDark
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.08),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : const [],
                        ),
                        child: Text(
                          filter.displayName,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelected ? primaryText : mutedText,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 16),

            // Section 3: Attention Filter Toggle (Task 8.5)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Needs Attention Only',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: primaryText,
                      ),
                    ),
                  ),
                  Switch.adaptive(
                    key: const Key('filter_sheet_attention_switch'),
                    value: _onlyNeedsAttention,
                    onChanged: (val) =>
                        setState(() => _onlyNeedsAttention = val),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Apply CTA
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                key: const Key('filter_sheet_apply_button'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                ),
                onPressed: () {
                  Navigator.of(context).pop(
                    ProductFilterResult(
                      lifecycleFilter: _lifecycleFilter,
                      onlyNeedsAttention: _onlyNeedsAttention,
                      sortOption: _sortOption,
                    ),
                  );
                },
                child: const Text(
                  'Apply',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

