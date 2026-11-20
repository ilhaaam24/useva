import 'package:intl/intl.dart';

/// Centralized consistent date formatting across Useva (Sprint 14 Task 14.7).
class AppDateFormatter {
  AppDateFormatter._();

  static final DateFormat _shortDate = DateFormat('dd MMM yyyy');
  static final DateFormat _longDate = DateFormat('dd MMMM yyyy');
  static final DateFormat _dateTime = DateFormat('dd MMM yyyy, HH:mm');

  static String short(DateTime date) => _shortDate.format(date);
  static String long(DateTime date) => _longDate.format(date);
  static String withTime(DateTime date) => _dateTime.format(date);
}

