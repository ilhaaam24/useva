import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../categories/domain/entities/category.dart';
import '../../domain/entities/dashboard_product_item.dart';
import 'dashboard_product_tile.dart';

class DashboardRecentSection extends StatelessWidget {
  final List<DashboardProductItem> items;
  final Map<String, Category> categoriesMap;
  final ValueChanged<String> onProductTap;

  const DashboardRecentSection({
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
      key: const Key('dashboard_recent_section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Baru Ditambahkan',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: isDark ? AppColors.offWhite : AppColors.darkCharcoal,
          ),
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

