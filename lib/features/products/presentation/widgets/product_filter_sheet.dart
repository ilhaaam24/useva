import 'package:flutter/material.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/theme/app_colors.dart';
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
    final surfaceColor =
        isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final subtleColor = isDark ? AppColors.subtleDark : AppColors.subtleLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final primaryText = isDark ? AppColors.offWhite : AppColors.darkCharcoal;
    final mutedText =
        isDark ? AppColors.mutedTextDark : AppColors.mutedTextLight;

    return Container(
      key: const Key('product_filter_bottom_sheet'),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        border: Border(
          top: BorderSide(color: borderColor, width: 1),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        14,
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
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Title Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Filter & Urutkan',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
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

            const SizedBox(height: 12),

            // Section 1: Sort Options (Task 8.6)
            Text(
              'Urutkan Berdasarkan',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: mutedText,
              ),
            ),
            const SizedBox(height: 8),
            Column(
              children: ProductSortOption.values.map((option) {
                final isSelected = _sortOption == option;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: InkWell(
                    key: Key('sort_option_${option.name}'),
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => setState(() => _sortOption = option),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected ? subtleColor : surfaceColor,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected
                              ? (isDark
                                  ? AppColors.primaryBlue
                                  : AppColors.darkCharcoal)
                              : borderColor,
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isSelected
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                            size: 18,
                            color: isSelected
                                ? (isDark
                                    ? AppColors.lightBlue
                                    : AppColors.darkCharcoal)
                                : mutedText,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              option.displayName,
                              style: TextStyle(
                                fontSize: 14,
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
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 14),

            // Section 2: Lifecycle Status Filter (Task 8.4)
            Text(
              'Status Siklus Hidup',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: mutedText,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: ProductLifecycleFilter.values.map((filter) {
                final isSelected = _lifecycleFilter == filter;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: filter == ProductLifecycleFilter.values.last
                          ? 0
                          : 8,
                    ),
                    child: GestureDetector(
                      key: Key('lifecycle_filter_${filter.name}'),
                      onTap: () => setState(() => _lifecycleFilter = filter),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? (isDark
                                  ? AppColors.primaryBlue
                                  : AppColors.darkCharcoal)
                              : surfaceColor,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSelected
                                ? (isDark
                                    ? AppColors.primaryBlue
                                    : AppColors.darkCharcoal)
                                : borderColor,
                            width: 1,
                          ),
                        ),
                        child: Text(
                          filter.displayName,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isSelected ? Colors.white : primaryText,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 16),

            // Section 3: Attention Filter Toggle (Task 8.5)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: subtleColor,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: borderColor, width: 1),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hanya Perlu Perhatian',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: primaryText,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Tampilkan produk expired, segera habis masa EXP, atau PAO berakhir.',
                          style: TextStyle(fontSize: 11, color: mutedText),
                        ),
                      ],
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
              height: 48,
              child: FilledButton(
                key: const Key('filter_sheet_apply_button'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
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
                  'Terapkan',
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

