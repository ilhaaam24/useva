import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

/// Centralized consistent Indonesian date formatting across Useva.
/// Automatically falls back safely if `initializeDateFormatting('id_ID')`
/// has not yet been called in an isolated unit/widget test.
class AppDateFormatter {
  AppDateFormatter._();

  static const String _locale = 'id_ID';
  static bool _isInitialized = false;

  static Future<void> initialize() async {
    if (_isInitialized) return;
    try {
      await initializeDateFormatting(_locale);
      _isInitialized = true;
    } catch (_) {
      _isInitialized = false;
    }
  }

  static DateFormat _build(String pattern) {
    if (_isInitialized) {
      try {
        return DateFormat(pattern, _locale);
      } catch (_) {}
    }
    return DateFormat(pattern);
  }

  static String short(DateTime date) => _build('dd MMM yyyy').format(date);
  static String long(DateTime date) => _build('dd MMMM yyyy').format(date);
  static String withTime(DateTime date) =>
      _build('dd MMM yyyy, HH:mm').format(date);
}
