import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_date_formatter.dart';
import '../../../../core/utils/platform_adaptive.dart';
import '../../../categories/domain/entities/category.dart';
import '../../domain/entities/dashboard_product_item.dart';

class DashboardProductTile extends StatefulWidget {
  final DashboardProductItem item;
  final Category? category;
  final VoidCallback onTap;

  const DashboardProductTile({
    super.key,
    required this.item,
    this.category,
    required this.onTap,
  });

  @override
  State<DashboardProductTile> createState() => _DashboardProductTileState();
}

class _DashboardProductTileState extends State<DashboardProductTile> {
  bool _isPressed = false;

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

  void _setPressed(bool value) {
    if (_isPressed == value) return;
    setState(() => _isPressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final isApple = PlatformAdaptive.isIOS(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final item = widget.item;
    final product = item.product;
    final catColor = _getCategoryColor(product.categoryId);
    final hasImage = product.imagePath != null && product.imagePath!.isNotEmpty;

    final Color reasonColor;
    final Color dotColor;
    if (item.dateStatus.isUrgent) {
      reasonColor =
          isDark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C);
      dotColor = AppColors.expired;
    } else if (item.dateStatus.isSoon) {
      reasonColor =
          isDark ? const Color(0xFFFDE68A) : const Color(0xFF92400E);
      dotColor = AppColors.expiringSoon;
    } else {
      reasonColor =
          isDark ? AppColors.mutedTextDark : AppColors.mutedTextLight;
      dotColor = AppColors.primaryBlue;
    }

    final surfaceColor = _isPressed
        ? (isDark ? AppColors.subtleDark : AppColors.subtleLight)
        : (isDark ? AppColors.surfaceDark : AppColors.surfaceLight);

    return AnimatedScale(
      scale: (_isPressed && !disableAnimations) ? 0.985 : 1.0,
      duration:
          disableAnimations ? Duration.zero : const Duration(milliseconds: 110),
      curve: Curves.easeOutCubic,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: surfaceColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onHighlightChanged: _setPressed,
            onTap: () {
              HapticFeedback.selectionClick();
              widget.onTap();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  // Leading Thumbnail or Category Icon (borderless tonal tile)
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color:
                          isDark ? AppColors.subtleDark : AppColors.subtleLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: hasImage
                          ? Image.file(
                              File(product.imagePath!),
                              width: 44,
                              height: 44,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  Center(
                                child: Icon(
                                  _getCategoryIcon(
                                    context,
                                    widget.category?.icon,
                                  ),
                                  color: catColor,
                                  size: 20,
                                ),
                              ),
                            )
                          : Center(
                              child: Icon(
                                _getCategoryIcon(
                                  context,
                                  widget.category?.icon,
                                ),
                                color: catColor,
                                size: 20,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 14),

                  // Product Name + Reason Label
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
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
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: dotColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                item.relevantDate != null
                                    ? '${item.statusLabel} · ${AppDateFormatter.short(item.relevantDate!)}'
                                    : item.statusLabel,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: item.dateStatus.needsAttention
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: reasonColor,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  if (item.dateStatus.needsAttention) ...[
                    const SizedBox(width: 8),
                    _buildCompactStatusBadge(context, item.dateStatus),
                  ],

                  const SizedBox(width: 4),
                  Icon(
                    isApple
                        ? CupertinoIcons.chevron_right
                        : Icons.chevron_right,
                    size: 16,
                    color: isDark
                        ? AppColors.mutedTextDark
                        : AppColors.mutedTextLight,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompactStatusBadge(
    BuildContext context,
    ProductDateStatus status,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isUrgent = status.isUrgent;

    final bgColor = isUrgent
        ? (isDark ? const Color(0xFF2D1A1E) : const Color(0xFFFEF2F2))
        : (isDark ? const Color(0xFF2D2417) : const Color(0xFFFFFBEB));
    final textColor = isUrgent
        ? (isDark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C))
        : (isDark ? const Color(0xFFFDE68A) : const Color(0xFF92400E));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.badgeLabel,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}
