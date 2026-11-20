import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/product_event.dart';

class LifecycleTimelineWidget extends StatelessWidget {
  final Product product;
  final List<ProductEvent> events;

  const LifecycleTimelineWidget({
    super.key,
    required this.product,
    required this.events,
  });

  List<ProductEvent> _buildEffectiveEvents() {
    if (events.isNotEmpty) {
      final sorted = List<ProductEvent>.from(events)
        ..sort((a, b) => a.eventDate.compareTo(b.eventDate));
      return sorted;
    }

    // Fallback timeline derived from product timestamps for legacy records
    final fallback = <ProductEvent>[
      ProductEvent(
        id: 'fallback_created',
        productId: product.id,
        eventType: EventType.created,
        eventDate: product.createdAt,
        note: 'Produk ditambahkan',
      ),
    ];

    if (product.openedDate != null) {
      fallback.add(
        ProductEvent(
          id: 'fallback_opened',
          productId: product.id,
          eventType: EventType.opened,
          eventDate: product.openedDate!,
          note: 'Produk mulai dibuka',
        ),
      );
    }
    if (product.consumedAt != null) {
      fallback.add(
        ProductEvent(
          id: 'fallback_consumed',
          productId: product.id,
          eventType: EventType.consumed,
          eventDate: product.consumedAt!,
          note: 'Produk selesai digunakan (habis)',
        ),
      );
    }
    if (product.discardedAt != null) {
      fallback.add(
        ProductEvent(
          id: 'fallback_discarded',
          productId: product.id,
          eventType: EventType.discarded,
          eventDate: product.discardedAt!,
          note: 'Produk dibuang',
        ),
      );
    }

    fallback.sort((a, b) => a.eventDate.compareTo(b.eventDate));
    return fallback;
  }

  Color _dotColorForEvent(EventType type) {
    switch (type) {
      case EventType.created:
        return AppColors.primaryBlue;
      case EventType.opened:
        return AppColors.personalCare;
      case EventType.updated:
        return AppColors.other;
      case EventType.consumed:
        return AppColors.safe;
      case EventType.discarded:
        return AppColors.expired;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final surfaceColor = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final mutedText = isDark ? AppColors.mutedTextDark : AppColors.mutedTextLight;
    final primaryText = isDark ? AppColors.offWhite : AppColors.darkCharcoal;
    final dateTimeFormatter = DateFormat('dd MMM yyyy, HH:mm');

    final timelineEvents = _buildEffectiveEvents();

    return Container(
      key: const Key('lifecycle_timeline_widget'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Column(
        children: List.generate(timelineEvents.length, (index) {
          final event = timelineEvents[index];
          final isLast = index == timelineEvents.length - 1;
          final dotColor = _dotColorForEvent(event.eventType);

          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 20,
                  child: Column(
                    children: [
                      const SizedBox(height: 4),
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: dotColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      if (!isLast)
                        Expanded(
                          child: Container(
                            width: 1.5,
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            color: borderColor,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              event.eventType.displayName,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: primaryText,
                              ),
                            ),
                            Text(
                              dateTimeFormatter.format(event.eventDate),
                              style: TextStyle(
                                fontSize: 11,
                                color: mutedText,
                              ),
                            ),
                          ],
                        ),
                        if (event.note != null && event.note!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            event.note!,
                            style: TextStyle(
                              fontSize: 12,
                              color: mutedText,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

