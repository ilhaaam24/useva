import 'package:equatable/equatable.dart';
import '../../../../core/constants/enums.dart';
import '../../../products/domain/entities/product.dart';

class DashboardProductItem extends Equatable {
  final Product product;
  final DateTime? relevantDate;
  final ReminderDateType? relevantDateType;
  final ProductDateStatus dateStatus;
  final String statusLabel;
  final int? daysRemaining;

  const DashboardProductItem({
    required this.product,
    required this.relevantDate,
    required this.relevantDateType,
    required this.dateStatus,
    required this.statusLabel,
    required this.daysRemaining,
  });

  /// Priority rank for Smart Use-First Dashboard sorting (Sprint 5 Task 5.8):
  /// 1 = Overdue (already passed)
  /// 2 = Today (due today)
  /// 3 = Upcoming / Dated future (closest first)
  /// 4 = Undated / Others
  int get priorityRank {
    if (daysRemaining == null) return 4;
    if (daysRemaining! < 0) return 1;
    if (daysRemaining! == 0) return 2;
    return 3;
  }

  bool get isOverdue => priorityRank == 1;
  bool get isToday => priorityRank == 2;
  bool get needsImmediateAttention => isOverdue || isToday;

  bool isUpcomingWithin(int days) =>
      daysRemaining != null && daysRemaining! > 0 && daysRemaining! <= days;

  @override
  List<Object?> get props => [
        product,
        relevantDate,
        relevantDateType,
        dateStatus,
        statusLabel,
        daysRemaining,
      ];
}

