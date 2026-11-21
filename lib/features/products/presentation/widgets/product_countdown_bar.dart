import 'package:flutter/material.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_date_formatter.dart';
import '../../domain/entities/product.dart';
import '../../domain/services/date_calculation_service.dart';

/// Visual countdown progress bar showing how much of a product's EXP or PAO
/// lifespan has elapsed from start (`openedDate` for PAO, `purchaseDate`/`createdAt`
/// for EXP) until the nearest relevant deadline.
class ProductCountdownBar extends StatelessWidget {
  final Product product;
  final RelevantDateInfo relevantInfo;
  final ProductDateStatus status;
  final DateTime? now;

  const ProductCountdownBar({
    super.key,
    required this.product,
    required this.relevantInfo,
    required this.status,
    this.now,
  });

  static DateTime _normalize(DateTime d) => DateTime.utc(d.year, d.month, d.day);

  double _computeElapsedFraction(DateTime start, DateTime end, DateTime today) {
    final totalDays = end.difference(start).inDays;
    if (totalDays <= 0) {
      return today.isBefore(end) ? 0.0 : 1.0;
    }
    final elapsedDays = today.difference(start).inDays;
    return (elapsedDays / totalDays).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    final startDate = relevantInfo.type == ReminderDateType.pao
        ? (product.openedDate ?? product.createdAt)
        : (product.purchaseDate ?? product.createdAt);
    final endDate = relevantInfo.date;
    final current = now ?? DateTime.now();

    final normalizedStart = _normalize(startDate);
    final normalizedEnd = _normalize(endDate);
    final normalizedToday = _normalize(current);

    final progress = _computeElapsedFraction(
      normalizedStart,
      normalizedEnd,
      normalizedToday,
    );
    final percentUsed = (progress * 100).round();

    final Color fillColor;
    if (status.isUrgent) {
      fillColor = AppColors.expired;
    } else if (status.isSoon) {
      fillColor = AppColors.expiringSoon;
    } else {
      fillColor = AppColors.safe;
    }

    final trackColor = isDark ? AppColors.surfaceDark : Colors.white;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final mutedText =
        isDark ? AppColors.mutedTextDark : AppColors.mutedTextLight;

    final startLabel = relevantInfo.type == ReminderDateType.pao
        ? 'Dibuka ${AppDateFormatter.short(startDate)}'
        : (product.purchaseDate != null
            ? 'Dibeli ${AppDateFormatter.short(startDate)}'
            : 'Dicatat ${AppDateFormatter.short(startDate)}');
    final endLabel =
        '${relevantInfo.type.displayName} ${AppDateFormatter.short(endDate)}';

    return Column(
      key: const Key('product_detail_countdown_bar'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 10),
        Semantics(
          label: 'Masa pakai terpakai $percentUsed persen, dari $startLabel hingga $endLabel',
          child: Container(
            height: 8,
            decoration: BoxDecoration(
              color: trackColor,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: borderColor, width: 0.5),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3.5),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0.0, end: progress),
                      duration: disableAnimations
                          ? Duration.zero
                          : const Duration(milliseconds: 320),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) {
                        return Container(
                          width: (constraints.maxWidth * value)
                              .clamp(0.0, constraints.maxWidth),
                          height: 8,
                          color: fillColor,
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                startLabel,
                style: TextStyle(fontSize: 11, color: mutedText),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$percentUsed% terpakai · $endLabel',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: mutedText,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
