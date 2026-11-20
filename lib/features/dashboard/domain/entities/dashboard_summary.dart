import 'package:equatable/equatable.dart';

class DashboardSummary extends Equatable {
  final int totalActive;
  final int storedCount;
  final int inUseCount;
  final int overdueCount;
  final int todayCount;
  final int upcomingCount;

  const DashboardSummary({
    required this.totalActive,
    required this.storedCount,
    required this.inUseCount,
    this.overdueCount = 0,
    this.todayCount = 0,
    this.upcomingCount = 0,
  });

  const DashboardSummary.empty()
      : totalActive = 0,
        storedCount = 0,
        inUseCount = 0,
        overdueCount = 0,
        todayCount = 0,
        upcomingCount = 0;

  int get attentionCount => overdueCount + todayCount;

  @override
  List<Object?> get props => [
        totalActive,
        storedCount,
        inUseCount,
        overdueCount,
        todayCount,
        upcomingCount,
      ];
}

