import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../bloc/dashboard_state.dart';

class DashboardSummaryCard extends StatelessWidget {
  final DashboardSummary summary;
  final DashboardMetricFilter selectedFilter;
  final ValueChanged<DashboardMetricFilter>? onFilterSelected;

  const DashboardSummaryCard({
    super.key,
    required this.summary,
    this.selectedFilter = DashboardMetricFilter.all,
    this.onFilterSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final animDuration =
        disableAnimations ? Duration.zero : const Duration(milliseconds: 280);

    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final surfaceColor =
        isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final subtleColor = isDark ? AppColors.subtleDark : AppColors.subtleLight;
    final primaryText = isDark ? AppColors.offWhite : AppColors.darkCharcoal;
    final mutedText =
        isDark ? AppColors.mutedTextDark : AppColors.mutedTextLight;

    final total = summary.totalActive;
    final attention = summary.attentionCount.clamp(0, total);
    final upcoming = summary.upcomingCount.clamp(0, total - attention);
    final safe = (total - attention - upcoming).clamp(0, total);
    final safePercent = total > 0 ? ((safe / total) * 100).round() : 0;

    return Container(
      key: const Key('dashboard_summary_card'),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Column(
        children: [
          // Freshness Overview Strip (real ratio of Safe / Upcoming / Attention)
          if (total > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Kondisi Stok Aktif',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: mutedText,
                        ),
                      ),
                      Text(
                        attention == 0 && upcoming == 0
                            ? 'Semua Aman'
                            : '$safePercent% Aman',
                        key: const Key('dashboard_freshness_label'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: attention > 0
                              ? (isDark
                                  ? const Color(0xFFFCA5A5)
                                  : const Color(0xFFB91C1C))
                              : (upcoming > 0
                                  ? (isDark
                                      ? const Color(0xFFFDE68A)
                                      : const Color(0xFF92400E))
                                  : (isDark
                                      ? const Color(0xFF6EE7B7)
                                      : const Color(0xFF065F46))),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _FreshnessProgressBar(
                    key: const Key('dashboard_freshness_bar'),
                    safeCount: safe,
                    upcomingCount: upcoming,
                    attentionCount: attention,
                    trackColor: subtleColor,
                    borderColor: borderColor,
                    duration: animDuration,
                  ),
                ],
              ),
            ),

          if (total > 0)
            Divider(height: 1, thickness: 1, color: borderColor),

          // Tappable Interactive Metric Row with Animated Counters
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                Expanded(
                  child: _InteractiveMetricTile(
                    key: const Key('summary_metric_all'),
                    countKey: const Key('summary_active_count'),
                    label: 'Produk Aktif',
                    count: summary.totalActive,
                    valueColor: primaryText,
                    labelColor: mutedText,
                    isSelected: selectedFilter == DashboardMetricFilter.all &&
                        onFilterSelected != null,
                    isDark: isDark,
                    duration: animDuration,
                    onTap: onFilterSelected != null
                        ? () {
                            HapticFeedback.selectionClick();
                            onFilterSelected!(DashboardMetricFilter.all);
                          }
                        : null,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _InteractiveMetricTile(
                    key: const Key('summary_metric_stored'),
                    countKey: const Key('summary_stored_count'),
                    label: 'Stored',
                    count: summary.storedCount,
                    valueColor: primaryText,
                    labelColor: mutedText,
                    isSelected:
                        selectedFilter == DashboardMetricFilter.stored,
                    isDark: isDark,
                    duration: animDuration,
                    onTap: onFilterSelected != null
                        ? () {
                            HapticFeedback.selectionClick();
                            onFilterSelected!(DashboardMetricFilter.stored);
                          }
                        : null,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _InteractiveMetricTile(
                    key: const Key('summary_metric_in_use'),
                    countKey: const Key('summary_in_use_count'),
                    label: 'In Use',
                    count: summary.inUseCount,
                    valueColor: isDark
                        ? const Color(0xFF6EE7B7)
                        : const Color(0xFF059669),
                    labelColor: mutedText,
                    isSelected: selectedFilter == DashboardMetricFilter.inUse,
                    isDark: isDark,
                    duration: animDuration,
                    onTap: onFilterSelected != null
                        ? () {
                            HapticFeedback.selectionClick();
                            onFilterSelected!(DashboardMetricFilter.inUse);
                          }
                        : null,
                  ),
                ),
              ],
            ),
          ),

          // Interactive Urgency Quick-Filter Strip
          if (summary.attentionCount > 0 || summary.upcomingCount > 0)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: subtleColor,
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(13),
                ),
                border: Border(
                  top: BorderSide(color: borderColor, width: 1),
                ),
              ),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (summary.attentionCount > 0)
                    _InteractiveStatusPill(
                      key: const Key('summary_pill_attention'),
                      dotColor: AppColors.expired,
                      text: '${summary.attentionCount} Perlu Perhatian',
                      textColor: isDark
                          ? const Color(0xFFFCA5A5)
                          : const Color(0xFFB91C1C),
                      activeBgColor: isDark
                          ? const Color(0xFF2D1A1E)
                          : const Color(0xFFFEF2F2),
                      activeBorderColor: isDark
                          ? const Color(0xFF991B1B)
                          : const Color(0xFFFCA5A5),
                      defaultBorderColor: borderColor,
                      surfaceColor: surfaceColor,
                      isSelected:
                          selectedFilter == DashboardMetricFilter.attention,
                      duration: animDuration,
                      onTap: onFilterSelected != null
                          ? () {
                              HapticFeedback.selectionClick();
                              onFilterSelected!(
                                DashboardMetricFilter.attention,
                              );
                            }
                          : null,
                    ),
                  if (summary.upcomingCount > 0)
                    _InteractiveStatusPill(
                      key: const Key('summary_pill_upcoming'),
                      dotColor: AppColors.expiringSoon,
                      text: '${summary.upcomingCount} Dalam 7 Hari',
                      textColor: isDark
                          ? const Color(0xFFFDE68A)
                          : const Color(0xFF92400E),
                      activeBgColor: isDark
                          ? const Color(0xFF2D2417)
                          : const Color(0xFFFFFBEB),
                      activeBorderColor: isDark
                          ? const Color(0xFF92400E)
                          : const Color(0xFFFCD34D),
                      defaultBorderColor: borderColor,
                      surfaceColor: surfaceColor,
                      isSelected:
                          selectedFilter == DashboardMetricFilter.upcoming,
                      duration: animDuration,
                      onTap: onFilterSelected != null
                          ? () {
                              HapticFeedback.selectionClick();
                              onFilterSelected!(DashboardMetricFilter.upcoming);
                            }
                          : null,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _FreshnessProgressBar extends StatelessWidget {
  final int safeCount;
  final int upcomingCount;
  final int attentionCount;
  final Color trackColor;
  final Color borderColor;
  final Duration duration;

  const _FreshnessProgressBar({
    super.key,
    required this.safeCount,
    required this.upcomingCount,
    required this.attentionCount,
    required this.trackColor,
    required this.borderColor,
    required this.duration,
  });

  @override
  Widget build(BuildContext context) {
    final total = safeCount + upcomingCount + attentionCount;
    if (total <= 0) return const SizedBox.shrink();

    final safeFraction = safeCount / total;
    final upcomingFraction = upcomingCount / total;
    final attentionFraction = attentionCount / total;

    return Semantics(
      label:
          'Proporsi stok aktif: $safeCount aman, $upcomingCount dalam 7 hari, $attentionCount perlu perhatian',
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
              final maxWidth = constraints.maxWidth;
              final activeSegments = [
                if (safeCount > 0) 1,
                if (upcomingCount > 0) 1,
                if (attentionCount > 0) 1,
              ].length;
              final gapWidth =
                  activeSegments > 1 ? 3.0 * (activeSegments - 1) : 0.0;
              final usableWidth =
                  (maxWidth - gapWidth).clamp(0.0, maxWidth);

              return Row(
                children: [
                  if (safeCount > 0)
                    _AnimatedBarSegment(
                      width: usableWidth * safeFraction,
                      color: AppColors.safe,
                      duration: duration,
                    ),
                  if (safeCount > 0 &&
                      (upcomingCount > 0 || attentionCount > 0))
                    const SizedBox(width: 3),
                  if (upcomingCount > 0)
                    _AnimatedBarSegment(
                      width: usableWidth * upcomingFraction,
                      color: AppColors.expiringSoon,
                      duration: duration,
                    ),
                  if (upcomingCount > 0 && attentionCount > 0)
                    const SizedBox(width: 3),
                  if (attentionCount > 0)
                    _AnimatedBarSegment(
                      width: usableWidth * attentionFraction,
                      color: AppColors.expired,
                      duration: duration,
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _AnimatedBarSegment extends StatelessWidget {
  final double width;
  final Color color;
  final Duration duration;

  const _AnimatedBarSegment({
    required this.width,
    required this.color,
    required this.duration,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: duration,
      curve: Curves.easeOutCubic,
      width: width.clamp(0.0, double.infinity),
      height: 8,
      color: color,
    );
  }
}

class _InteractiveMetricTile extends StatelessWidget {
  final Key countKey;
  final String label;
  final int count;
  final Color valueColor;
  final Color labelColor;
  final bool isSelected;
  final bool isDark;
  final Duration duration;
  final VoidCallback? onTap;

  const _InteractiveMetricTile({
    super.key,
    required this.countKey,
    required this.label,
    required this.count,
    required this.valueColor,
    required this.labelColor,
    required this.isSelected,
    required this.isDark,
    required this.duration,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isSelected
        ? (isDark ? const Color(0xFF172538) : const Color(0xFFEFF6FF))
        : (isDark ? AppColors.subtleDark : AppColors.subtleLight);
    final borderColor = isSelected
        ? (isDark ? AppColors.lightBlue : AppColors.primaryBlue)
        : (isDark ? AppColors.borderDark : AppColors.borderLight);

    return Semantics(
      button: onTap != null,
      selected: isSelected,
      label: '$label: $count',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: borderColor,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TweenAnimationBuilder<int>(
                  tween: IntTween(begin: 0, end: count),
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) {
                    return Text(
                      '$value',
                      key: countKey,
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: isSelected
                            ? (isDark
                                ? AppColors.lightBlue
                                : AppColors.primaryBlue)
                            : valueColor,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? (isDark
                            ? AppColors.offWhite
                            : AppColors.darkCharcoal)
                        : labelColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InteractiveStatusPill extends StatelessWidget {
  final Color dotColor;
  final String text;
  final Color textColor;
  final Color activeBgColor;
  final Color activeBorderColor;
  final Color defaultBorderColor;
  final Color surfaceColor;
  final bool isSelected;
  final Duration duration;
  final VoidCallback? onTap;

  const _InteractiveStatusPill({
    super.key,
    required this.dotColor,
    required this.text,
    required this.textColor,
    required this.activeBgColor,
    required this.activeBorderColor,
    required this.defaultBorderColor,
    required this.surfaceColor,
    required this.isSelected,
    required this.duration,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      selected: isSelected,
      label: text,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isSelected ? activeBgColor : surfaceColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isSelected ? activeBorderColor : defaultBorderColor,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Row(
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
            ),
          ),
        ),
      ),
    );
  }
}
