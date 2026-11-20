import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/platform_adaptive.dart';
import '../../../categories/domain/entities/category.dart';
import '../../domain/entities/dashboard_product_item.dart';
import 'dashboard_product_tile.dart';

class DashboardAttentionSection extends StatefulWidget {
  final List<DashboardProductItem> items;
  final Map<String, Category> categoriesMap;
  final ValueChanged<String> onProductTap;

  const DashboardAttentionSection({
    super.key,
    required this.items,
    required this.categoriesMap,
    required this.onProductTap,
  });

  @override
  State<DashboardAttentionSection> createState() =>
      _DashboardAttentionSectionState();
}

class _DashboardAttentionSectionState extends State<DashboardAttentionSection> {
  bool _isExpanded = true;

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();

    final isApple = PlatformAdaptive.isIOS(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final duration =
        disableAnimations ? Duration.zero : const Duration(milliseconds: 200);

    return Column(
      key: const Key('dashboard_attention_section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          key: const Key('attention_section_header'),
          borderRadius: BorderRadius.circular(8),
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _isExpanded = !_isExpanded);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Text(
                  'Perlu Perhatian',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color:
                        isDark ? AppColors.offWhite : AppColors.darkCharcoal,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF2D1A1E)
                        : const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF991B1B)
                          : const Color(0xFFFCA5A5),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    '${widget.items.length}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? const Color(0xFFFCA5A5)
                          : const Color(0xFFB91C1C),
                    ),
                  ),
                ),
                const Spacer(),
                AnimatedRotation(
                  turns: _isExpanded ? 0.0 : -0.25,
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  child: Icon(
                    isApple
                        ? CupertinoIcons.chevron_down
                        : Icons.keyboard_arrow_down,
                    size: 18,
                    color: isDark
                        ? AppColors.mutedTextDark
                        : AppColors.mutedTextLight,
                  ),
                ),
              ],
            ),
          ),
        ),
        AnimatedCrossFade(
          firstChild: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Column(
              children: widget.items
                  .map(
                    (item) => DashboardProductTile(
                      item: item,
                      category: widget.categoriesMap[item.product.categoryId],
                      onTap: () => widget.onProductTap(item.product.id),
                    ),
                  )
                  .toList(),
            ),
          ),
          secondChild: const SizedBox.shrink(),
          crossFadeState: _isExpanded
              ? CrossFadeState.showFirst
              : CrossFadeState.showSecond,
          duration: duration,
          sizeCurve: Curves.easeOutCubic,
        ),
      ],
    );
  }
}
