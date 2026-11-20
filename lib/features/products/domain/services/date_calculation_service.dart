import 'package:equatable/equatable.dart';
import '../../../../core/constants/enums.dart';
import '../entities/product.dart';

class RelevantDateInfo extends Equatable {
  final DateTime date;
  final ReminderDateType type;

  const RelevantDateInfo({
    required this.date,
    required this.type,
  });

  @override
  List<Object?> get props => [date, type];
}

class DateCalculationService {
  static const int defaultSoonThresholdDays = 7;

  const DateCalculationService();

  /// Calculates PAO end date from [openedDate] + [paoValue] in [paoUnit].
  /// Uses true calendar month/year addition and clamps overflowing end-of-month
  /// dates (e.g., Jan 31 + 1M = Feb 28 or Feb 29 in leap years).
  /// Returns null if [openedDate] or [paoValue] is null or [paoValue] <= 0.
  DateTime? calculatePaoEndDate(
    DateTime? openedDate,
    int? paoValue,
    PaoUnit? paoUnit,
  ) {
    if (openedDate == null || paoValue == null || paoValue <= 0) {
      return null;
    }

    final unit = paoUnit ?? PaoUnit.month;
    final monthsToAdd = unit == PaoUnit.year ? paoValue * 12 : paoValue;

    final zeroBasedMonth = (openedDate.month - 1) + monthsToAdd;
    final targetYear = openedDate.year + (zeroBasedMonth ~/ 12);
    final targetMonth = (zeroBasedMonth % 12) + 1;
    final maxDayInTargetMonth = _daysInMonth(targetYear, targetMonth);
    final targetDay = openedDate.day > maxDayInTargetMonth
        ? maxDayInTargetMonth
        : openedDate.day;

    return DateTime(targetYear, targetMonth, targetDay);
  }

  /// Calculates the PAO end date for a [Product] if both openedDate and paoValue exist.
  DateTime? calculatePaoEndDateForProduct(Product product) {
    return calculatePaoEndDate(
      product.openedDate,
      product.paoValue,
      product.paoUnit,
    );
  }

  /// Returns the earliest relevant date between EXP and PAO end date along with
  /// which date type it represents. When both fall on the exact same calendar
  /// date, EXP takes precedence.
  RelevantDateInfo? getRelevantDateInfo(Product product) {
    final expDate =
        product.expiryDate != null ? _dateOnly(product.expiryDate!) : null;
    final paoEndDate = calculatePaoEndDateForProduct(product);

    if (expDate == null && paoEndDate == null) {
      return null;
    }
    if (expDate != null && paoEndDate == null) {
      return RelevantDateInfo(date: expDate, type: ReminderDateType.expiry);
    }
    if (expDate == null && paoEndDate != null) {
      return RelevantDateInfo(date: paoEndDate, type: ReminderDateType.pao);
    }

    if (paoEndDate!.isBefore(expDate!)) {
      return RelevantDateInfo(date: paoEndDate, type: ReminderDateType.pao);
    }
    return RelevantDateInfo(date: expDate, type: ReminderDateType.expiry);
  }

  /// Returns the earliest relevant date between EXP and PAO end date.
  DateTime? getRelevantDate(Product product) {
    return getRelevantDateInfo(product)?.date;
  }

  /// Returns calendar day difference from [now] (defaults to local today) to [targetDate].
  /// Negative means past, 0 means today, positive means days remaining.
  int daysUntil(DateTime targetDate, {DateTime? now}) {
    final today = now ?? DateTime.now();
    final utcToday = DateTime.utc(today.year, today.month, today.day);
    final utcTarget =
        DateTime.utc(targetDate.year, targetDate.month, targetDate.day);
    return utcTarget.difference(utcToday).inDays;
  }

  /// Evaluates the current [ProductDateStatus] of [product] relative to [now].
  ProductDateStatus getDateStatus(
    Product product, {
    DateTime? now,
    int soonThresholdDays = defaultSoonThresholdDays,
  }) {
    final relevant = getRelevantDateInfo(product);
    if (relevant == null) {
      return ProductDateStatus.ok;
    }

    final diff = daysUntil(relevant.date, now: now);

    if (relevant.type == ReminderDateType.expiry) {
      if (diff < 0) return ProductDateStatus.expired;
      if (diff == 0) return ProductDateStatus.expiringToday;
      if (diff <= soonThresholdDays) return ProductDateStatus.expiringSoon;
      return ProductDateStatus.ok;
    } else {
      if (diff < 0) return ProductDateStatus.paoEnded;
      if (diff == 0) return ProductDateStatus.paoEndingToday;
      if (diff <= soonThresholdDays) return ProductDateStatus.paoEndingSoon;
      return ProductDateStatus.ok;
    }
  }

  /// Returns a clear Indonesian explanation label for the product's date status.
  /// Examples: "EXP dalam 3 hari", "PAO berakhir hari ini", "Tanggal EXP telah terlewati".
  String getDateStatusLabel(Product product, {DateTime? now}) {
    final relevant = getRelevantDateInfo(product);
    if (relevant == null) {
      return 'Tanggal belum dicatat';
    }

    final diff = daysUntil(relevant.date, now: now);

    if (relevant.type == ReminderDateType.expiry) {
      if (diff < 0) return 'Tanggal EXP telah terlewati';
      if (diff == 0) return 'EXP berakhir hari ini';
      return 'EXP dalam $diff hari';
    } else {
      if (diff < 0) return 'Masa PAO telah berakhir';
      if (diff == 0) return 'PAO berakhir hari ini';
      return 'PAO berakhir dalam $diff hari';
    }
  }

  int _daysInMonth(int year, int month) {
    return DateTime(year, month + 1, 0).day;
  }

  DateTime _dateOnly(DateTime dt) {
    return DateTime(dt.year, dt.month, dt.day);
  }
}

