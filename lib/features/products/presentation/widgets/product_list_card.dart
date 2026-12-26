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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasImage = product.imagePath != null && product.imagePath!.isNotEmpty;
    final dateStatus = dateCalculationService.getDateStatus(product, now: now);
    final dateStatusLabel = dateCalculationService.getDateStatusLabel(
      product,
      now: now,
    );
    final relevantInfo = dateCalculationService.getRelevantDateInfo(product);
    final mutedText = isDark
        ? AppColors.mutedTextDark
        : AppColors.mutedTextLight;

    final Color avatarBg;
    final Color avatarIconColor;
    final Color rightStatusColor;
    if (dateStatus.isUrgent) {
      avatarBg = isDark ? const Color(0xFF3A1D22) : const Color(0xFFFFECEB);
      avatarIconColor = AppColors.expired;
      rightStatusColor = isDark
          ? const Color(0xFFFF6961)
          : const Color(0xFFD70015);
    } else if (dateStatus.isSoon) {
      avatarBg = isDark ? const Color(0xFF3A2D18) : const Color(0xFFFFF4E5);
      avatarIconColor = AppColors.expiringSoon;
      rightStatusColor = isDark
          ? const Color(0xFFFFB340)
          : const Color(0xFFB25000);
    } else if (product.lifecycleStatus == LifecycleStatus.inUse) {
      avatarBg = isDark ? const Color(0xFF143222) : const Color(0xFFEAF9EE);
      avatarIconColor = AppColors.safe;
      rightStatusColor = isDark
          ? const Color(0xFF30D158)
          : const Color(0xFF1E7E34);
    } else {
      avatarBg = isDark ? AppColors.subtleDark : AppColors.subtleLight;
      avatarIconColor = mutedText;
      rightStatusColor = isDark ? AppColors.offWhite : AppColors.inkLight;
    }

    final subtitleParts = <String>[
      if (product.brand != null && product.brand!.isNotEmpty) product.brand!,
      if (product.storageLocation != null &&
          product.storageLocation!.isNotEmpty)
        product.storageLocation!,
      if (product.quantity != null)
        '${product.quantity! % 1 == 0 ? product.quantity!.toInt() : product.quantity} ${product.unit ?? "item"}',
    ];
    if (subtitleParts.isEmpty && category != null) {
      subtitleParts.add(category!.name);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Material(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Circular soft-tinted thumbnail / category icon
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: avatarBg,
                        shape: BoxShape.circle,
                      ),
                      child: ClipOval(
                        child: hasImage
                            ? (enableHero
                                  ? Hero(
                                      tag: 'product_photo_${product.id}',
                                      child: Image.file(
                                        File(product.imagePath!),
                                        width: 40,
                                        height: 40,
                                        fit: BoxFit.cover,
                                        key: const Key(
                                          'product_thumbnail_image',
                                        ),
                                        errorBuilder:
                                            (context, error, stackTrace) =>
                                                Center(
                                                  child: Icon(
                                                    _getCategoryIcon(
                                                      context,
                                                      category?.icon,
                                                    ),
                                                    color: avatarIconColor,
                                                    size: 19,
                                                    key: const Key(
                                                      'product_thumbnail_icon',
                                                    ),
                                                  ),
                                                ),
                                      ),
                                    )
                                  : Image.file(
                                      File(product.imagePath!),
                                      width: 40,
                                      height: 40,
                                      fit: BoxFit.cover,
                                      key: const Key('product_thumbnail_image'),
                                      errorBuilder:
                                          (context, error, stackTrace) =>
                                              Center(
                                                child: Icon(
                                                  _getCategoryIcon(
                                                    context,
                                                    category?.icon,
                                                  ),
                                                  color: avatarIconColor,
                                                  size: 19,
                                                  key: const Key(
                                                    'product_thumbnail_icon',
                                                  ),
                                                ),
                                              ),
                                    ))
                            : Center(
                                child: Icon(
                                  _getCategoryIcon(context, category?.icon),
                                  color: avatarIconColor,
                                  size: 19,
                                  key: const Key('product_thumbnail_icon'),
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Left column: Product Name + 1-line metadata
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.name,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.1,
                              color: isDark
                                  ? AppColors.offWhite
                                  : AppColors.darkCharcoal,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (subtitleParts.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              subtitleParts.join(' · '),
                              style: TextStyle(
                                fontSize: 12,
                                color: mutedText,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(width: 10),

                    // Right column: Concise status + nearest relevant date
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          product.lifecycleStatus.displayName,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: rightStatusColor,
                          ),
                        ),
                        if (relevantInfo != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            '${relevantInfo.type.displayName}: ${AppDateFormatter.short(relevantInfo.date)}',
                            style: TextStyle(fontSize: 11.5, color: mutedText),
                          ),
                        ] else if (product.paoValue != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            'PAO: ${product.paoValue}${product.paoUnit?.shortLabel ?? "M"}',
                            style: TextStyle(fontSize: 11.5, color: mutedText),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),

                // Compact urgency strip only when attention is needed
                if (dateStatus.needsAttention) ...[
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.only(left: 52),
                    child: _buildDateStatusChip(
                      context: context,
                      status: dateStatus,
                      detailLabel: dateStatusLabel,
                    ),
                  ),
                ],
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
        ? (isDark ? const Color(0xFF3A1D22) : const Color(0xFFFFECEB))
        : (isDark ? const Color(0xFF3A2D18) : const Color(0xFFFFF4E5));
    final dotColor = isUrgent ? AppColors.expired : AppColors.expiringSoon;
    final textColor = isUrgent
        ? (isDark ? const Color(0xFFFF6961) : const Color(0xFFD70015))
        : (isDark ? const Color(0xFFFFB340) : const Color(0xFFB25000));

    return Container(
      key: const Key('product_date_status_badge'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '${status.badgeLabel} · $detailLabel',
              style: TextStyle(
                fontSize: 11.5,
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
}
