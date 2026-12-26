import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/ios_surface.dart';
import '../../domain/services/history_analytics_service.dart';

class HistoryInsightsCard extends StatelessWidget {
  final HistoryInsights insights;
  final String? topWastedCategoryName;

  const HistoryInsightsCard({
    super.key,
    required this.insights,
    this.topWastedCategoryName,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.offWhite : AppColors.inkLight;
    final mutedText =
        isDark ? AppColors.mutedTextDark : AppColors.mutedTextLight;
    final subtleColor = isDark ? AppColors.subtleDark : AppColors.subtleLight;

    final currency = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    final hasWaste = insights.totalDiscarded > 0;
    final accentColor = hasWaste && insights.usageEfficiencyPercent < 70
        ? AppColors.expiringSoon
        : AppColors.safe;

    return Container(
      key: const Key('history_insights_card'),
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.all(14),
      decoration: IosSurface.cardDecoration(context, radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Usage Summary',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '${insights.totalConsumed} consumed · ${insights.totalDiscarded} discarded',
                      style: TextStyle(fontSize: 12, color: mutedText),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: isDark ? 0.2 : 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${insights.usageEfficiencyPercent}% Used',
                  key: const Key('history_efficiency_badge'),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: accentColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Efficiency progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 5,
              child: LinearProgressIndicator(
                value: insights.usageEfficiencyRatio,
                backgroundColor: hasWaste
                    ? AppColors.expired.withValues(alpha: isDark ? 0.35 : 0.2)
                    : subtleColor,
                valueColor: AlwaysStoppedAnimation<Color>(accentColor),
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Value metrics row
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: subtleColor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Value Used',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: mutedText,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        currency.format(insights.totalConsumedValue),
                        key: const Key('history_consumed_value'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: primaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: insights.totalDiscardedValue > 0
                        ? (isDark
                            ? const Color(0xFF2D1619)
                            : const Color(0xFFFFF1F2))
                        : subtleColor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Value Wasted',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: mutedText,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        currency.format(insights.totalDiscardedValue),
                        key: const Key('history_discarded_value'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: insights.totalDiscardedValue > 0
                              ? (isDark
                                  ? const Color(0xFFFF6961)
                                  : AppColors.expired)
                              : AppColors.safe,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          if (topWastedCategoryName != null &&
              insights.topWastedCategoryCount > 0) ...[
            const SizedBox(height: 8),
            Text(
              'Most discarded: $topWastedCategoryName (${insights.topWastedCategoryCount})',
              key: const Key('history_top_wasted_category'),
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: mutedText,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
