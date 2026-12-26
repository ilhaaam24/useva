import 'package:equatable/equatable.dart';

class ParsedExpiryCandidate extends Equatable {
  final DateTime date;
  final String rawMatch;
  final int score;

  const ParsedExpiryCandidate({
    required this.date,
    required this.rawMatch,
    required this.score,
  });

  bool get isLikelyExpiry => score >= 10;

  @override
  List<Object?> get props => [date, rawMatch, score];
}

/// Extracts and ranks expiry date candidates from raw packaging OCR text.
/// Supports Indonesian and English month names, numeric formats (DD/MM/YYYY,
/// YYYY-MM-DD, DD.MM.YY, MM/YYYY, MM/YY), and disambiguates EXP vs MFG lines.
class ExpiryDateParser {
  const ExpiryDateParser();

  static const Map<String, int> _monthMap = {
    'JAN': 1,
    'JANUARI': 1,
    'JANUARY': 1,
    'FEB': 2,
    'FEBRUARI': 2,
    'FEBRUARY': 2,
    'MAR': 3,
    'MARET': 3,
    'MARCH': 3,
    'APR': 4,
    'APRIL': 4,
    'MEI': 5,
    'MAY': 5,
    'JUN': 6,
    'JUNI': 6,
    'JUNE': 6,
    'JUL': 7,
    'JULI': 7,
    'JULY': 7,
    'AGU': 8,
    'AGS': 8,
    'AUG': 8,
    'AGUSTUS': 8,
    'AUGUST': 8,
    'SEP': 9,
    'SEPT': 9,
    'SEPTEMBER': 9,
    'OKT': 10,
    'OCT': 10,
    'OKTOBER': 10,
    'OCTOBER': 10,
    'NOV': 11,
    'NOVEMBER': 11,
    'DES': 12,
    'DEC': 12,
    'DESEMBER': 12,
    'DECEMBER': 12,
  };

  static final RegExp _expiryHintRegex = RegExp(
    r'(EXP(?:IRY|IRED)?|ED|BB|BBE|BEST\s*BEFORE|USE\s*BY|BAIK\s*DIGUNAKAN|KEDALUWARSA|KADALUARSA|EX\b)',
    caseSensitive: false,
  );

  static final RegExp _mfgHintRegex = RegExp(
    r'(MFG|MFD|PROD(?:UCTION)?|PRD|DIBUAT|TGL\s*PROD)',
    caseSensitive: false,
  );

  static final RegExp _ymdRegex = RegExp(
    r'\b(20\d{2})\s*[-/. ]\s*(\d{1,2})\s*[-/. ]\s*(\d{1,2})\b',
  );

  static final RegExp _dmyRegex = RegExp(
    r'\b(\d{1,2})\s*[-/. ]\s*(\d{1,2})\s*[-/. ]\s*(20\d{2}|\d{2})\b',
  );

  static final RegExp _dMonYRegex = RegExp(
    r'\b(\d{1,2})\s*[-/. ]\s*([A-Za-z]{3,9})\s*[-/. ,]?\s*(20\d{2}|\d{2})\b',
  );

  static final RegExp _monYRegex = RegExp(
    r'\b([A-Za-z]{3,9})\s*[-/. ,]?\s*(20\d{2}|\d{2})\b',
  );

  static final RegExp _myRegex = RegExp(
    r'\b(0?[1-9]|1[0-2])\s*[-/.]\s*(20\d{2}|\d{2})\b',
  );

  static final RegExp _compactYmdRegex = RegExp(
    r'(?:EXP|ED|BB|BBE)\s*[:.]?\s*(20\d{2})(0[1-9]|1[0-2])(0[1-9]|[12]\d|3[01])\b',
    caseSensitive: false,
  );

  /// Returns the highest-confidence expiry date found in [rawText], or null.
  DateTime? parseBestExpiryDate(String rawText, {DateTime? now}) {
    final candidates = extractCandidates(rawText, now: now);
    if (candidates.isEmpty) return null;
    return candidates.first.date;
  }

  /// Extracts all valid date candidates sorted by expiry likelihood (highest first).
  List<ParsedExpiryCandidate> extractCandidates(
    String rawText, {
    DateTime? now,
  }) {
    if (rawText.trim().isEmpty) return const [];

    final referenceNow = now ?? DateTime.now();
    final today = DateTime(
      referenceNow.year,
      referenceNow.month,
      referenceNow.day,
    );

    final byDateKey = <String, ParsedExpiryCandidate>{};

    void recordCandidate(
      DateTime? date,
      String rawMatch,
      String line,
      int matchStart, {
      int bonus = 0,
    }) {
      if (date == null) return;
      if (date.year < 2000 || date.year > 2050) return;

      final score = _scoreCandidate(
        date: date,
        line: line,
        matchStart: matchStart,
        today: today,
      ) + bonus;

      final key =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      final existing = byDateKey[key];
      if (existing == null || score > existing.score) {
        byDateKey[key] = ParsedExpiryCandidate(
          date: date,
          rawMatch: rawMatch.trim(),
          score: score,
        );
      }
    }

    final lines = rawText.split(RegExp(r'[\r\n]+'));
    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;

      // 1. Compact YYYYMMDD right after EXP/ED/BB
      for (final m in _compactYmdRegex.allMatches(line)) {
        final year = int.tryParse(m.group(1)!);
        final month = int.tryParse(m.group(2)!);
        final day = int.tryParse(m.group(3)!);
        recordCandidate(
          _buildValidDate(year, month, day),
          m.group(0)!,
          line,
          m.start,
          bonus: 15,
        );
      }

      // 2. YYYY-MM-DD / YYYY.MM.DD / YYYY/MM/DD
      for (final m in _ymdRegex.allMatches(line)) {
        final year = int.tryParse(m.group(1)!);
        final month = int.tryParse(m.group(2)!);
        final day = int.tryParse(m.group(3)!);
        recordCandidate(
          _buildValidDate(year, month, day),
          m.group(0)!,
          line,
          m.start,
          bonus: 10,
        );
      }

      // 3. DD/MM/YYYY or DD.MM.YY (or MM/DD/YYYY fallback if second > 12)
      for (final m in _dmyRegex.allMatches(line)) {
        final a = int.tryParse(m.group(1)!);
        final b = int.tryParse(m.group(2)!);
        final y = _normalizeYear(int.tryParse(m.group(3)!));
        if (a == null || b == null || y == null) continue;

        DateTime? parsed;
        if (b >= 1 && b <= 12 && a >= 1 && a <= 31) {
          parsed = _buildValidDate(y, b, a);
        } else if (a >= 1 && a <= 12 && b >= 1 && b <= 31) {
          parsed = _buildValidDate(y, a, b);
        }
        recordCandidate(parsed, m.group(0)!, line, m.start, bonus: 10);
      }

      // 4a. DD MMM YYYY / DD MMM YY (e.g. "15 AUG 2027", "08 DES 26")
      final coveredSpans = <(int, int)>[];
      for (final m in _dMonYRegex.allMatches(line)) {
        final monthToken = m.group(2)!.toUpperCase();
        final month = _monthMap[monthToken];
        if (month == null) continue;
        final year = _normalizeYear(int.tryParse(m.group(3)!));
        final day = int.tryParse(m.group(1)!);
        final parsed = _buildValidDate(year, month, day);
        if (parsed != null) {
          coveredSpans.add((m.start, m.end));
          recordCandidate(parsed, m.group(0)!, line, m.start, bonus: 14);
        }
      }

      // 4b. MMM YYYY / MMM YY (e.g. "OKT 2027", "DES 26") when not inside a DD MMM YYYY match
      for (final m in _monYRegex.allMatches(line)) {
        final overlaps = coveredSpans.any(
          (span) => m.start >= span.$1 && m.end <= span.$2,
        );
        if (overlaps) continue;
        final monthToken = m.group(1)!.toUpperCase();
        final month = _monthMap[monthToken];
        if (month == null) continue;
        final year = _normalizeYear(int.tryParse(m.group(2)!));
        if (year == null) continue;
        final lastDay = DateTime(year, month + 1, 0);
        recordCandidate(lastDay, m.group(0)!, line, m.start, bonus: 10);
      }

      // 5. MM/YYYY or MM/YY (only when not part of a longer DD/MM/YYYY match)
      for (final m in _myRegex.allMatches(line)) {
        final beforeChar = m.start > 0 ? line[m.start - 1] : '';
        if (beforeChar == '/' || beforeChar == '-' || beforeChar == '.') {
          continue;
        }
        final month = int.tryParse(m.group(1)!);
        final year = _normalizeYear(int.tryParse(m.group(2)!));
        if (month == null || year == null) continue;
        final lastDay = DateTime(year, month + 1, 0);
        recordCandidate(lastDay, m.group(0)!, line, m.start, bonus: 5);
      }
    }

    final results = byDateKey.values.toList()
      ..sort((a, b) {
        final cmp = b.score.compareTo(a.score);
        if (cmp != 0) return cmp;
        return b.date.compareTo(a.date);
      });

    return results;
  }

  int _scoreCandidate({
    required DateTime date,
    required String line,
    required int matchStart,
    required DateTime today,
  }) {
    int score = 0;

    final prefixStart = (matchStart - 28).clamp(0, line.length);
    final prefix = line.substring(prefixStart, matchStart);

    if (_expiryHintRegex.hasMatch(prefix)) {
      score += 50;
    } else if (_mfgHintRegex.hasMatch(prefix)) {
      score -= 60;
    } else if (_expiryHintRegex.hasMatch(line) && !_mfgHintRegex.hasMatch(line)) {
      score += 25;
    } else if (_mfgHintRegex.hasMatch(line) && !_expiryHintRegex.hasMatch(line)) {
      score -= 35;
    }

    final daysDiff = date.difference(today).inDays;
    if (daysDiff >= 0 && daysDiff <= 365 * 12) {
      score += 15;
    } else if (daysDiff < -365 * 2) {
      score -= 20;
    }

    return score;
  }

  int? _normalizeYear(int? raw) {
    if (raw == null) return null;
    if (raw >= 2000 && raw <= 2050) return raw;
    if (raw >= 0 && raw <= 50) return 2000 + raw;
    return null;
  }

  DateTime? _buildValidDate(int? year, int? month, int? day) {
    if (year == null || month == null || day == null) return null;
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    final candidate = DateTime(year, month, day);
    if (candidate.year != year ||
        candidate.month != month ||
        candidate.day != day) {
      return null;
    }
    return candidate;
  }
}
