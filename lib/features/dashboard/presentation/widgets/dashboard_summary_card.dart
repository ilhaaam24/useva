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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Freshness Overview Strip (real ratio of Safe / Upcoming / Attention)
          if (total > 0) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Kondisi Stok Aktif',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: mutedText,
                  ),
                ),
                Text(
                  attention == 0 && upcoming == 0
                      ? 'Semua Aman'
                      : '$safePercent% Aman',
                  key: const Key('dashboard_freshness_label'),
                  style: TextStyle(
                    fontSize: 12.5,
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
            const SizedBox(height: 10),
            _FreshnessProgressBar(
              key: const Key('dashboard_freshness_bar'),
              safeCount: safe,
              upcomingCount: upcoming,
              attentionCount: attention,
              trackColor: subtleColor,
              duration: animDuration,
            ),
            const SizedBox(height: 14),
          ],

          // Tappable Interactive Metric Row with Animated Counters
          Row(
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
                  isSelected: selectedFilter == DashboardMetricFilter.stored,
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

          // Interactive Urgency Quick-Filter Strip
          if (summary.attentionCount > 0 || summary.upcomingCount > 0) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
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
                        ? const Color(0xFF3A1D22)
                        : const Color(0xFFFEE2E2),
                    idleBgColor: isDark
                        ? const Color(0xFF2B1A1E)
                        : const Color(0xFFFEF2F2),
                    isSelected:
                        selectedFilter == DashboardMetricFilter.attention,
                    duration: animDuration,
                    onTap: onFilterSelected != null
                        ? () {
                            HapticFeedback.selectionClick();
                            onFilterSelected!(DashboardMetricFilter.attention);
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
                        ? const Color(0xFF3A2D18)
                        : const Color(0xFFFEF3C7),
                    idleBgColor: isDark
                        ? const Color(0xFF2B2216)
                        : const Color(0xFFFFFBEB),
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
          ],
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
  final Duration duration;

  const _FreshnessProgressBar({
    super.key,
    required this.safeCount,
    required this.upcomingCount,
    required this.attentionCount,
    required this.trackColor,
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
        height: 6,
        decoration: BoxDecoration(
          color: trackColor,
          borderRadius: BorderRadius.circular(3),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(3),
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
      height: 6,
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
        ? (isDark ? const Color(0xFF1D304D) : const Color(0xFFEFF6FF))
        : (isDark ? AppColors.subtleDark : AppColors.subtleLight);

    return Semantics(
      button: onTap != null,
      selected: isSelected,
      label: '$label: $count',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(12),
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
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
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
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected
                        ? (isDark
                            ? AppColors.lightBlue
                            : AppColors.primaryBlue)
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
  final Color idleBgColor;
  final bool isSelected;
  final Duration duration;
  final VoidCallback? onTap;

  const _InteractiveStatusPill({
    super.key,
    required this.dotColor,
    required this.text,
    required this.textColor,
    required this.activeBgColor,
    required this.idleBgColor,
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
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: isSelected ? activeBgColor : idleBgColor,
              borderRadius: BorderRadius.circular(10),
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
                const SizedBox(width: 7),
                Text(
                  text,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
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
