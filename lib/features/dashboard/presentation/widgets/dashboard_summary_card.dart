import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/ios_surface.dart';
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
        disableAnimations ? Duration.zero : const Duration(milliseconds: 260);

    final subtleColor = isDark ? AppColors.subtleDark : AppColors.subtleLight;
    final primaryText = isDark ? AppColors.offWhite : AppColors.inkLight;
    final mutedText =
        isDark ? AppColors.mutedTextDark : AppColors.mutedTextLight;

    final total = summary.totalActive;
    final attention = summary.attentionCount.clamp(0, total);
    final upcoming = summary.upcomingCount.clamp(0, total - attention);
    final safe = (total - attention - upcoming).clamp(0, total);
    final safePercent = total > 0 ? ((safe / total) * 100).round() : 0;

    return Container(
      key: const Key('dashboard_summary_card'),
      padding: const EdgeInsets.all(14),
      decoration: IosSurface.cardDecoration(context, radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (total > 0) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Active Stock',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.1,
                    color: mutedText,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: attention > 0
                        ? (isDark
                            ? const Color(0xFF3A1D22)
                            : const Color(0xFFFFECEB))
                        : (upcoming > 0
                            ? (isDark
                                ? const Color(0xFF3A2D18)
                                : const Color(0xFFFFF4E5))
                            : (isDark
                                ? const Color(0xFF143222)
                                : const Color(0xFFEAF9EE))),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    attention == 0 && upcoming == 0
                        ? 'All Safe'
                        : '$safePercent% Safe',
                    key: const Key('dashboard_freshness_label'),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: attention > 0
                          ? (isDark
                              ? const Color(0xFFFF6961)
                              : const Color(0xFFD70015))
                          : (upcoming > 0
                              ? (isDark
                                  ? const Color(0xFFFFB340)
                                  : const Color(0xFFB25000))
                              : (isDark
                                  ? const Color(0xFF30D158)
                                  : const Color(0xFF1E7E34))),
                    ),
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
            const SizedBox(height: 12),
          ],

          // Tappable Interactive Metric Row with Concentric Rounded Blocks
          Row(
            children: [
              Expanded(
                child: _InteractiveMetricTile(
                  key: const Key('summary_metric_all'),
                  countKey: const Key('summary_active_count'),
                  label: 'Active Products',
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
              const SizedBox(width: 10),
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
              const SizedBox(width: 10),
              Expanded(
                child: _InteractiveMetricTile(
                  key: const Key('summary_metric_in_use'),
                  countKey: const Key('summary_in_use_count'),
                  label: 'In Use',
                  count: summary.inUseCount,
                  valueColor: isDark
                      ? const Color(0xFF30D158)
                      : const Color(0xFF1E7E34),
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

          if (summary.attentionCount > 0 || summary.upcomingCount > 0) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (summary.attentionCount > 0)
                  _InteractiveStatusPill(
                    key: const Key('summary_pill_attention'),
                    dotColor: AppColors.expired,
                    text: '${summary.attentionCount} Needs Attention',
                    textColor: isDark
                        ? const Color(0xFFFF6961)
                        : const Color(0xFFD70015),
                    activeBgColor: isDark
                        ? const Color(0xFF451F24)
                        : const Color(0xFFFFD6D4),
                    idleBgColor: isDark
                        ? const Color(0xFF331B1F)
                        : const Color(0xFFFFECEB),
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
                    text: '${summary.upcomingCount} Within 7 Days',
                    textColor: isDark
                        ? const Color(0xFFFFB340)
                        : const Color(0xFFB25000),
                    activeBgColor: isDark
                        ? const Color(0xFF473315)
                        : const Color(0xFFFFE5BF),
                    idleBgColor: isDark
                        ? const Color(0xFF332614)
                        : const Color(0xFFFFF4E5),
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
          'Active stock breakdown: $safeCount safe, $upcomingCount within 7 days, $attentionCount needing attention',
      child: Container(
        height: 5,
        decoration: BoxDecoration(
          color: trackColor,
          borderRadius: BorderRadius.circular(999),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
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
      height: 5,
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
        ? (isDark ? const Color(0xFF1C2E4A) : const Color(0xFFE5F1FF))
        : (isDark ? AppColors.subtleDark : AppColors.subtleLight);

    return Semantics(
      button: onTap != null,
      selected: isSelected,
      label: '$label: $count',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(14),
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
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                        height: 1.1,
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
                    fontSize: 11,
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
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isSelected ? activeBgColor : idleBgColor,
              borderRadius: BorderRadius.circular(999),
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
