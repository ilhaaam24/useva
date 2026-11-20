import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/platform_adaptive.dart';
import '../../../categories/domain/entities/category.dart';
import '../../domain/entities/dashboard_product_item.dart';
import 'dashboard_product_tile.dart';

class DashboardUpcomingSection extends StatefulWidget {
  final List<DashboardProductItem> items;
  final Map<String, Category> categoriesMap;
  final ValueChanged<String> onProductTap;

  const DashboardUpcomingSection({
    super.key,
    required this.items,
    required this.categoriesMap,
    required this.onProductTap,
  });

  @override
  State<DashboardUpcomingSection> createState() =>
      _DashboardUpcomingSectionState();
}

class _DashboardUpcomingSectionState extends State<DashboardUpcomingSection> {
  bool _isExpanded = true;

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();

    final isApple = PlatformAdaptive.isIOS(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 200);

    return Column(
      key: const Key('dashboard_upcoming_section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          key: const Key('upcoming_section_header'),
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
                  'Dalam 7 Hari',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppColors.offWhite : AppColors.darkCharcoal,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF2D2417)
                        : const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF92400E)
                          : const Color(0xFFFCD34D),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    '${widget.items.length}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? const Color(0xFFFDE68A)
                          : const Color(0xFF92400E),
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
