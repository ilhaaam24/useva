import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_date_formatter.dart';
import '../../../../core/utils/platform_adaptive.dart';
import '../../../categories/domain/entities/category.dart';
import '../../domain/entities/product.dart';
import '../../domain/services/date_calculation_service.dart';

class ProductListCard extends StatelessWidget {
  final Product product;
  final Category? category;
  final VoidCallback onTap;
  final DateCalculationService dateCalculationService;
  final DateTime? now;
  final bool enableHero;

  const ProductListCard({
    super.key,
    required this.product,
    this.category,
    required this.onTap,
    this.dateCalculationService = const DateCalculationService(),
    this.now,
    this.enableHero = false,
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

  @override
  Widget build(BuildContext context) {
    final isApple = PlatformAdaptive.isIOS(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final catColor = _getCategoryColor(product.categoryId);
    final hasImage = product.imagePath != null && product.imagePath!.isNotEmpty;
    final dateStatus = dateCalculationService.getDateStatus(product, now: now);
    final dateStatusLabel =
        dateCalculationService.getDateStatusLabel(product, now: now);
    final paoEndDate =
        dateCalculationService.calculatePaoEndDateForProduct(product);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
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
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Category Icon or Image Thumbnail Indicator
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.subtleDark : AppColors.subtleLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isDark ? AppColors.borderDark : AppColors.borderLight,
                      width: 1,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: hasImage
                        ? (enableHero
                            ? Hero(
                                tag: 'product_photo_${product.id}',
                                child: Image.file(
                                  File(product.imagePath!),
                                  width: 44,
                                  height: 44,
                                  fit: BoxFit.cover,
                                  key: const Key('product_thumbnail_image'),
                                  errorBuilder: (context, error, stackTrace) =>
                                      Center(
                                    child: Icon(
                                      _getCategoryIcon(context, category?.icon),
                                      color: catColor,
                                      size: 22,
                                      key: const Key('product_thumbnail_icon'),
                                    ),
                                  ),
                                ),
                              )
                            : Image.file(
                                File(product.imagePath!),
                                width: 44,
                                height: 44,
                                fit: BoxFit.cover,
                                key: const Key('product_thumbnail_image'),
                                errorBuilder: (context, error, stackTrace) =>
                                    Center(
                                  child: Icon(
                                    _getCategoryIcon(context, category?.icon),
                                    color: catColor,
                                    size: 22,
                                    key: const Key('product_thumbnail_icon'),
                                  ),
                                ),
                              ))
                        : Center(
                            child: Icon(
                              _getCategoryIcon(context, category?.icon),
                              color: catColor,
                              size: 22,
                              key: const Key('product_thumbnail_icon'),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),

                // Product Info & Metadata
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
                          _buildStatusBadge(context, product.lifecycleStatus),
                        ],
                      ),

                      if (product.brand != null &&
                          product.brand!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          product.brand!,
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark
                                ? AppColors.mutedTextDark
                                : AppColors.mutedTextLight,
                          ),
                        ),
                      ],

                      // Date Status Badge (Expired, Expiring Soon, PAO Ending, etc.)
                      if (dateStatus.needsAttention) ...[
                        const SizedBox(height: 6),
                        _buildDateStatusChip(
                          context: context,
                          status: dateStatus,
                          detailLabel: dateStatusLabel,
                        ),
                      ],

                      const SizedBox(height: 6),

                      // Date Badges (EXP & PAO separated cleanly)
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (product.expiryDate != null)
                            _buildDateChip(
                              context: context,
                              icon: isApple
                                  ? CupertinoIcons.calendar
                                  : Icons.event_busy_outlined,
                              label:
                                  'EXP: ${AppDateFormatter.short(product.expiryDate!)}',
                              color: AppColors.primaryBlue,
                            ),
                          if (product.paoValue != null)
                            _buildDateChip(
                              context: context,
                              icon: isApple
                                  ? CupertinoIcons.timer
                                  : Icons.timelapse_outlined,
                              label: paoEndDate != null
                                  ? 'PAO: ${AppDateFormatter.short(paoEndDate)}'
                                  : 'PAO: ${product.paoValue}${product.paoUnit?.shortLabel ?? "M"}',
                              color: AppColors.skincareAndBeauty,
                            ),
                          if (product.openedDate != null)
                            _buildDateChip(
                              context: context,
                              icon: isApple
                                  ? CupertinoIcons.lock_open
                                  : Icons.lock_open_outlined,
                              label:
                                  'Dibuka: ${AppDateFormatter.short(product.openedDate!)}',
                              color: AppColors.info,
                            ),
                          if (product.expiryDate == null &&
                              product.paoValue == null &&
                              product.openedDate == null)
                            _buildDateChip(
                              context: context,
                              icon: isApple
                                  ? CupertinoIcons.calendar
                                  : Icons.event_note_outlined,
                              label: 'Tanpa tanggal EXP/PAO',
                              color: isDark
                                  ? AppColors.mutedTextDark
                                  : AppColors.mutedTextLight,
                            ),
                        ],
                      ),

                      // Location & Notes snippet if available
                      if ((product.storageLocation != null &&
                              product.storageLocation!.isNotEmpty) ||
                          (product.quantity != null)) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            if (product.storageLocation != null &&
                                product.storageLocation!.isNotEmpty) ...[
                              Icon(
                                isApple
                                    ? CupertinoIcons.location
                                    : Icons.location_on_outlined,
                                size: 12,
                                color: isDark
                                    ? AppColors.mutedTextDark
                                    : AppColors.mutedTextLight,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                product.storageLocation!,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark
                                      ? AppColors.mutedTextDark
                                      : AppColors.mutedTextLight,
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            if (product.quantity != null) ...[
                              Icon(
                                isApple
                                    ? CupertinoIcons.cube_box
                                    : Icons.inventory_outlined,
                                size: 12,
                                color: isDark
                                    ? AppColors.mutedTextDark
                                    : AppColors.mutedTextLight,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                '${product.quantity! % 1 == 0 ? product.quantity!.toInt() : product.quantity} ${product.unit ?? "item"}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark
                                      ? AppColors.mutedTextDark
                                      : AppColors.mutedTextLight,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                if (isApple)
                  Padding(
                    padding: const EdgeInsets.only(top: 12, left: 4),
                    child: Icon(
                      CupertinoIcons.chevron_right,
                      size: 14,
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
    );
  }

  Widget _buildDateStatusChip({
    required BuildContext context,
    required ProductDateStatus status,
    required String detailLabel,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isUrgent = status.isUrgent;

    final bgColor = isUrgent
        ? (isDark ? const Color(0xFF2D1A1E) : const Color(0xFFFEF2F2))
        : (isDark ? const Color(0xFF2D2417) : const Color(0xFFFFFBEB));
    final borderColor = isUrgent
        ? (isDark ? const Color(0xFF991B1B) : const Color(0xFFFCA5A5))
        : (isDark ? const Color(0xFF92400E) : const Color(0xFFFCD34D));
    final dotColor = isUrgent ? AppColors.expired : AppColors.expiringSoon;
    final textColor = isUrgent
        ? (isDark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C))
        : (isDark ? const Color(0xFFFDE68A) : const Color(0xFF92400E));

    return Container(
      key: const Key('product_date_status_badge'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              '${status.badgeLabel} · $detailLabel',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(BuildContext context, LifecycleStatus status) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isStored = status == LifecycleStatus.stored;
    final dotColor = isStored ? const Color(0xFF9CA3AF) : AppColors.safe;
    final textColor = isDark
        ? (isStored ? const Color(0xFFD1D5DB) : const Color(0xFF6EE7B7))
        : (isStored ? const Color(0xFF374151) : const Color(0xFF065F46));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: isDark ? AppColors.subtleDark : AppColors.subtleLight,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            status.displayName,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateChip({
    required BuildContext context,
    required IconData icon,
    required String label,
    required Color color,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: isDark ? AppColors.subtleDark : const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
          width: 1,
        ),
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
              fontWeight: FontWeight.w600,
              color: isDark ? AppColors.offWhite : const Color(0xFF374151),
            ),
          ),
        ],
      ),
    );
  }
}
