import 'package:flutter_test/flutter_test.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/features/products/domain/entities/product.dart';
import 'package:useva/features/products/domain/services/date_calculation_service.dart';

void main() {
  const service = DateCalculationService();

  Product buildProduct({
    DateTime? expiryDate,
    DateTime? openedDate,
    int? paoValue,
    PaoUnit? paoUnit,
  }) {
    return Product(
      id: 'prod_test',
      name: 'Serum Vitamin C',
      categoryId: 'cat_skincare_beauty',
      expiryDate: expiryDate,
      openedDate: openedDate,
      paoValue: paoValue,
      paoUnit: paoUnit,
      lifecycleStatus:
          openedDate != null ? LifecycleStatus.inUse : LifecycleStatus.stored,
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );
  }

  // =========================================================================
  // Task 4.6: Unit tests for calculatePaoEndDate
  // =========================================================================
  group('calculatePaoEndDate', () {
    test('normal case: 10 Jan 2026 + 6M = 10 Jul 2026', () {
      final result = service.calculatePaoEndDate(
        DateTime(2026, 1, 10),
        6,
        PaoUnit.month,
      );
      expect(result, equals(DateTime(2026, 7, 10)));
    });

    test('year rollover with months: 15 Nov 2026 + 3M = 15 Feb 2027', () {
      final result = service.calculatePaoEndDate(
        DateTime(2026, 11, 15),
        3,
        PaoUnit.month,
      );
      expect(result, equals(DateTime(2027, 2, 15)));
    });

    test('end of month clamping (non-leap year): 31 Jan 2025 + 1M = 28 Feb 2025', () {
      final result = service.calculatePaoEndDate(
        DateTime(2025, 1, 31),
        1,
        PaoUnit.month,
      );
      expect(result, equals(DateTime(2025, 2, 28)));
    });

    test('end of month clamping (leap year): 31 Jan 2024 + 1M = 29 Feb 2024', () {
      final result = service.calculatePaoEndDate(
        DateTime(2024, 1, 31),
        1,
        PaoUnit.month,
      );
      expect(result, equals(DateTime(2024, 2, 29)));
    });

    test('end of month clamping 31 -> 30: 31 Aug 2026 + 1M = 30 Sep 2026', () {
      final result = service.calculatePaoEndDate(
        DateTime(2026, 8, 31),
        1,
        PaoUnit.month,
      );
      expect(result, equals(DateTime(2026, 9, 30)));
    });

    test('year addition normal case: 15 Mar 2026 + 2Y = 15 Mar 2028', () {
      final result = service.calculatePaoEndDate(
        DateTime(2026, 3, 15),
        2,
        PaoUnit.year,
      );
      expect(result, equals(DateTime(2028, 3, 15)));
    });

    test('year addition on leap day to non-leap year: 29 Feb 2024 + 1Y = 28 Feb 2025', () {
      final result = service.calculatePaoEndDate(
        DateTime(2024, 2, 29),
        1,
        PaoUnit.year,
      );
      expect(result, equals(DateTime(2025, 2, 28)));
    });

    test('year addition on leap day to leap year: 29 Feb 2024 + 4Y = 29 Feb 2028', () {
      final result = service.calculatePaoEndDate(
        DateTime(2024, 2, 29),
        4,
        PaoUnit.year,
      );
      expect(result, equals(DateTime(2028, 2, 29)));
    });

    test('PAO = 0 returns null', () {
      final result = service.calculatePaoEndDate(
        DateTime(2026, 5, 1),
        0,
        PaoUnit.month,
      );
      expect(result, isNull);
    });

    test('negative PAO returns null', () {
      final result = service.calculatePaoEndDate(
        DateTime(2026, 5, 1),
        -3,
        PaoUnit.month,
      );
      expect(result, isNull);
    });

    test('null openedDate or null paoValue returns null', () {
      expect(
        service.calculatePaoEndDate(null, 6, PaoUnit.month),
        isNull,
      );
      expect(
        service.calculatePaoEndDate(DateTime(2026, 5, 1), null, PaoUnit.month),
        isNull,
      );
    });
  });

  // =========================================================================
  // Task 4.7: Unit tests for getRelevantDate & getRelevantDateInfo
  // =========================================================================
  group('getRelevantDate', () {
    test('returns EXP when only EXP is set', () {
      final product = buildProduct(expiryDate: DateTime(2026, 12, 15));

      expect(service.getRelevantDate(product), equals(DateTime(2026, 12, 15)));
      expect(
        service.getRelevantDateInfo(product),
        equals(RelevantDateInfo(
          date: DateTime(2026, 12, 15),
          type: ReminderDateType.expiry,
        )),
      );
    });

    test('returns PAO end date when only openedDate + PAO is set', () {
      final product = buildProduct(
        openedDate: DateTime(2026, 1, 10),
        paoValue: 6,
        paoUnit: PaoUnit.month,
      );

      expect(service.getRelevantDate(product), equals(DateTime(2026, 7, 10)));
      expect(
        service.getRelevantDateInfo(product),
        equals(RelevantDateInfo(
          date: DateTime(2026, 7, 10),
          type: ReminderDateType.pao,
        )),
      );
    });

    test('returns earlier date when both EXP and PAO exist (PAO earlier)', () {
      final product = buildProduct(
        expiryDate: DateTime(2027, 6, 1),
        openedDate: DateTime(2026, 1, 10),
        paoValue: 6,
        paoUnit: PaoUnit.month, // PAO end = 10 Jul 2026
      );

      expect(service.getRelevantDate(product), equals(DateTime(2026, 7, 10)));
      expect(
        service.getRelevantDateInfo(product)?.type,
        equals(ReminderDateType.pao),
      );
    });

    test('returns earlier date when both EXP and PAO exist (EXP earlier)', () {
      final product = buildProduct(
        expiryDate: DateTime(2026, 5, 1),
        openedDate: DateTime(2026, 1, 10),
        paoValue: 12,
        paoUnit: PaoUnit.month, // PAO end = 10 Jan 2027
      );

      expect(service.getRelevantDate(product), equals(DateTime(2026, 5, 1)));
      expect(
        service.getRelevantDateInfo(product)?.type,
        equals(ReminderDateType.expiry),
      );
    });

    test('prefers EXP when EXP and PAO end date fall on the exact same day', () {
      final product = buildProduct(
        expiryDate: DateTime(2026, 7, 10),
        openedDate: DateTime(2026, 1, 10),
        paoValue: 6,
        paoUnit: PaoUnit.month,
      );

      expect(service.getRelevantDate(product), equals(DateTime(2026, 7, 10)));
      expect(
        service.getRelevantDateInfo(product)?.type,
        equals(ReminderDateType.expiry),
      );
    });

    test('returns null when neither EXP nor PAO end date is available', () {
      final noDates = buildProduct();
      final paoWithoutOpened = buildProduct(paoValue: 12, paoUnit: PaoUnit.month);

      expect(service.getRelevantDate(noDates), isNull);
      expect(service.getRelevantDate(paoWithoutOpened), isNull);
    });
  });

  // =========================================================================
  // Task 4.8: Unit tests for getDateStatus & getDateStatusLabel
  // =========================================================================
  group('getDateStatus and getDateStatusLabel', () {
    final referenceNow = DateTime(2026, 11, 20, 14, 30);

    test('EXP already passed -> expired', () {
      final product = buildProduct(expiryDate: DateTime(2026, 11, 19));

      expect(
        service.getDateStatus(product, now: referenceNow),
        equals(ProductDateStatus.expired),
      );
      expect(
        service.getDateStatusLabel(product, now: referenceNow),
        equals('Tanggal EXP telah terlewati'),
      );
    });

    test('EXP is today -> expiringToday', () {
      final product = buildProduct(expiryDate: DateTime(2026, 11, 20));

      expect(
        service.getDateStatus(product, now: referenceNow),
        equals(ProductDateStatus.expiringToday),
      );
      expect(
        service.getDateStatusLabel(product, now: referenceNow),
        equals('EXP berakhir hari ini'),
      );
    });

    test('EXP within 7 days (3 days and 7 days boundary) -> expiringSoon', () {
      final in3Days = buildProduct(expiryDate: DateTime(2026, 11, 23));
      final in7Days = buildProduct(expiryDate: DateTime(2026, 11, 27));

      expect(
        service.getDateStatus(in3Days, now: referenceNow),
        equals(ProductDateStatus.expiringSoon),
      );
      expect(
        service.getDateStatusLabel(in3Days, now: referenceNow),
        equals('EXP dalam 3 hari'),
      );

      expect(
        service.getDateStatus(in7Days, now: referenceNow),
        equals(ProductDateStatus.expiringSoon),
      );
      expect(
        service.getDateStatusLabel(in7Days, now: referenceNow),
        equals('EXP dalam 7 hari'),
      );
    });

    test('EXP beyond 7 days (8 days) -> ok', () {
      final in8Days = buildProduct(expiryDate: DateTime(2026, 11, 28));

      expect(
        service.getDateStatus(in8Days, now: referenceNow),
        equals(ProductDateStatus.ok),
      );
      expect(
        service.getDateStatusLabel(in8Days, now: referenceNow),
        equals('EXP dalam 8 hari'),
      );
    });

    test('PAO already passed -> paoEnded', () {
      final product = buildProduct(
        openedDate: DateTime(2026, 5, 10),
        paoValue: 6,
        paoUnit: PaoUnit.month, // ends 10 Nov 2026
      );

      expect(
        service.getDateStatus(product, now: referenceNow),
        equals(ProductDateStatus.paoEnded),
      );
      expect(
        service.getDateStatusLabel(product, now: referenceNow),
        equals('Masa PAO telah berakhir'),
      );
    });

    test('PAO ends today -> paoEndingToday', () {
      final product = buildProduct(
        openedDate: DateTime(2026, 5, 20),
        paoValue: 6,
        paoUnit: PaoUnit.month, // ends 20 Nov 2026
      );

      expect(
        service.getDateStatus(product, now: referenceNow),
        equals(ProductDateStatus.paoEndingToday),
      );
      expect(
        service.getDateStatusLabel(product, now: referenceNow),
        equals('PAO berakhir hari ini'),
      );
    });

    test('PAO ends within 7 days -> paoEndingSoon', () {
      final product = buildProduct(
        openedDate: DateTime(2026, 5, 25),
        paoValue: 6,
        paoUnit: PaoUnit.month, // ends 25 Nov 2026 (5 days from 20 Nov)
      );

      expect(
        service.getDateStatus(product, now: referenceNow),
        equals(ProductDateStatus.paoEndingSoon),
      );
      expect(
        service.getDateStatusLabel(product, now: referenceNow),
        equals('PAO berakhir dalam 5 hari'),
      );
    });

    test('PAO ends beyond 7 days -> ok', () {
      final product = buildProduct(
        openedDate: DateTime(2026, 6, 20),
        paoValue: 6,
        paoUnit: PaoUnit.month, // ends 20 Dec 2026 (30 days from 20 Nov)
      );

      expect(
        service.getDateStatus(product, now: referenceNow),
        equals(ProductDateStatus.ok),
      );
      expect(
        service.getDateStatusLabel(product, now: referenceNow),
        equals('PAO berakhir dalam 30 hari'),
      );
    });

    test('product without dates -> ok and fallback label', () {
      final product = buildProduct();

      expect(
        service.getDateStatus(product, now: referenceNow),
        equals(ProductDateStatus.ok),
      );
      expect(
        service.getDateStatusLabel(product, now: referenceNow),
        equals('Tanggal belum dicatat'),
      );
    });

    test('uses closer date status when both EXP and PAO exist', () {
      final product = buildProduct(
        expiryDate: DateTime(2027, 12, 31), // far away
        openedDate: DateTime(2026, 5, 22),
        paoValue: 6,
        paoUnit: PaoUnit.month, // ends 22 Nov 2026 -> 2 days away!
      );

      expect(
        service.getDateStatus(product, now: referenceNow),
        equals(ProductDateStatus.paoEndingSoon),
      );
      expect(
        service.getDateStatusLabel(product, now: referenceNow),
        equals('PAO berakhir dalam 2 hari'),
      );
    });
  });
}

