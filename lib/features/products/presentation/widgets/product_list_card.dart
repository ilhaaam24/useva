import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../categories/domain/entities/category.dart';
import '../../domain/entities/product.dart';

class ProductListCard extends StatelessWidget {
  final Product product;
  final Category? category;
  final VoidCallback onTap;

  const ProductListCard({
    super.key,
    required this.product,
    this.category,
    required this.onTap,
  });

  IconData _getCategoryIcon(String? iconName) {
    switch (iconName) {
      case 'fastfood':
      case 'restaurant':
        return Icons.restaurant_outlined;
      case 'spa':
      case 'face':
        return Icons.spa_outlined;
      case 'home':
      case 'cleaning_services':
        return Icons.home_outlined;
      case 'soap':
      case 'sanitizer':
        return Icons.soap_outlined;
      default:
        return Icons.category_outlined;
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
    final dateFormatter = DateFormat('dd MMM yyyy');
    final catColor = _getCategoryColor(product.categoryId);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Category Icon Avatar
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: catColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _getCategoryIcon(category?.icon),
                  color: catColor,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),

              // Product Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Name & Status Badge
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            product.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _buildStatusBadge(context, product.lifecycleStatus),
                      ],
                    ),

                    if (product.brand != null && product.brand!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        product.brand!,
                        style: TextStyle(
                          fontSize: 13,
                          color: Theme.of(context).colorScheme.outline,
                        ),
                      ),
                    ],

                    const SizedBox(height: 8),

                    // Date Badges (EXP & PAO separated as per PRD)
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        if (product.expiryDate != null)
                          _buildDateChip(
                            context: context,
                            icon: Icons.event_busy_outlined,
                            label: 'EXP: ${dateFormatter.format(product.expiryDate!)}',
                            color: AppColors.primaryBlue,
                          ),
                        if (product.paoValue != null)
                          _buildDateChip(
                            context: context,
                            icon: Icons.timelapse_outlined,
                            label: 'PAO: ${product.paoValue}${product.paoUnit?.shortLabel ?? "M"}',
                            color: AppColors.skincareAndBeauty,
                          ),
                        if (product.openedDate != null)
                          _buildDateChip(
                            context: context,
                            icon: Icons.lock_open_outlined,
                            label: 'Dibuka: ${dateFormatter.format(product.openedDate!)}',
                            color: AppColors.info,
                          ),
                      ],
                    ),

                    // Location tag if exists
                    if (product.storageLocation != null &&
                        product.storageLocation!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            Icons.place_outlined,
                            size: 14,
                            color: Theme.of(context).colorScheme.outline,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            product.storageLocation!,
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context).colorScheme.outline,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(BuildContext context, LifecycleStatus status) {
    final isStored = status == LifecycleStatus.stored;
    final color = isStored ? AppColors.other : AppColors.safe;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: color.withValues(alpha: 0.4),
          width: 0.8,
        ),
      ),
      child: Text(
        status.displayName,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Widget _buildDateChip({
    required BuildContext context,
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
