import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../categories/domain/entities/category.dart';
import '../../domain/entities/dashboard_product_item.dart';
import 'dashboard_product_tile.dart';

class DashboardAttentionSection extends StatelessWidget {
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
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      key: const Key('dashboard_attention_section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Perlu Perhatian',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: isDark ? AppColors.offWhite : AppColors.darkCharcoal,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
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
                '${items.length}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isDark
                      ? const Color(0xFFFCA5A5)
                      : const Color(0xFFB91C1C),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...items.map(
          (item) => DashboardProductTile(
            item: item,
            category: categoriesMap[item.product.categoryId],
            onTap: () => onProductTap(item.product.id),
          ),
        ),
      ],
    );
  }
}

