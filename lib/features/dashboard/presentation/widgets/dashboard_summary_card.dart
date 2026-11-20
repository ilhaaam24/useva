import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/dashboard_summary.dart';

class DashboardSummaryCard extends StatelessWidget {
  final DashboardSummary summary;

  const DashboardSummaryCard({
    super.key,
    required this.summary,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final surfaceColor = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final subtleColor = isDark ? AppColors.subtleDark : AppColors.subtleLight;
    final primaryText = isDark ? AppColors.offWhite : AppColors.darkCharcoal;
    final mutedText = isDark ? AppColors.mutedTextDark : AppColors.mutedTextLight;

    return Container(
      key: const Key('dashboard_summary_card'),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: _buildMetric(
                      label: 'Produk Aktif',
                      count: summary.totalActive,
                      valueColor: primaryText,
                      labelColor: mutedText,
                      keyName: 'summary_active_count',
                    ),
                  ),
                  VerticalDivider(
                    width: 16,
                    thickness: 1,
                    color: borderColor,
                  ),
                  Expanded(
                    child: _buildMetric(
                      label: 'Stored',
                      count: summary.storedCount,
                      valueColor: primaryText,
                      labelColor: mutedText,
                      keyName: 'summary_stored_count',
                    ),
                  ),
                  VerticalDivider(
                    width: 16,
                    thickness: 1,
                    color: borderColor,
                  ),
                  Expanded(
                    child: _buildMetric(
                      label: 'In Use',
                      count: summary.inUseCount,
                      valueColor: isDark
                          ? const Color(0xFF6EE7B7)
                          : const Color(0xFF059669),
                      labelColor: mutedText,
                      keyName: 'summary_in_use_count',
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (summary.attentionCount > 0 || summary.upcomingCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: subtleColor,
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(13),
                ),
                border: Border(
                  top: BorderSide(color: borderColor, width: 1),
                ),
              ),
              child: Row(
                children: [
                  if (summary.attentionCount > 0) ...[
                    _buildStatusPill(
                      dotColor: AppColors.expired,
                      text: '${summary.attentionCount} Perlu Perhatian',
                      textColor: isDark
                          ? const Color(0xFFFCA5A5)
                          : const Color(0xFFB91C1C),
                    ),
                    if (summary.upcomingCount > 0) const SizedBox(width: 14),
                  ],
                  if (summary.upcomingCount > 0)
                    _buildStatusPill(
                      dotColor: AppColors.expiringSoon,
                      text: '${summary.upcomingCount} Dalam 7 Hari',
                      textColor: isDark
                          ? const Color(0xFFFDE68A)
                          : const Color(0xFF92400E),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMetric({
    required String label,
    required int count,
    required Color valueColor,
    required Color labelColor,
    required String keyName,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$count',
          key: Key(keyName),
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: labelColor,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusPill({
    required Color dotColor,
    required String text,
    required Color textColor,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: dotColor,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          text,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
      ],
    );
  }
}

