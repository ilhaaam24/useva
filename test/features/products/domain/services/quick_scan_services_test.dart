import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:useva/features/products/domain/services/barcode_lookup_service.dart';
import 'package:useva/features/products/domain/services/expiry_date_parser.dart';

void main() {
  group('ExpiryDateParser', () {
    const parser = ExpiryDateParser();
    final refNow = DateTime(2026, 6, 1);

    test('parses EXP over MFG when both are printed on packaging', () {
      const ocrText = '''
      LOT 25A09
      MFG 10 JAN 2025
      EXP 10 JAN 2027
      ''';

      final candidates = parser.extractCandidates(ocrText, now: refNow);
      expect(candidates, hasLength(2));
      expect(candidates.first.date, equals(DateTime(2027, 1, 10)));
      expect(candidates.first.isLikelyExpiry, isTrue);
    });

    test('supports Indonesian month names and 2-digit years', () {
      expect(
        parser.parseBestExpiryDate('BB 08 DES 26', now: refNow),
        equals(DateTime(2026, 12, 8)),
      );
      expect(
        parser.parseBestExpiryDate(
          'BAIK DIGUNAKAN SEBELUM 20 MEI 2028',
          now: refNow,
        ),
        equals(DateTime(2028, 5, 20)),
      );
      expect(
        parser.parseBestExpiryDate('EXP OKT 2027', now: refNow),
        equals(DateTime(2027, 10, 31)),
      );
    });

    test('supports numeric DD/MM/YYYY, YYYY-MM-DD, MM/YYYY, MM/YY, and compact EXP', () {
      expect(
        parser.parseBestExpiryDate('ED: 25/12/2027', now: refNow),
        equals(DateTime(2027, 12, 25)),
      );
      expect(
        parser.parseBestExpiryDate('EXP 2027-04-15', now: refNow),
        equals(DateTime(2027, 4, 15)),
      );
      expect(
        parser.parseBestExpiryDate('EXP 08/2027', now: refNow),
        equals(DateTime(2027, 8, 31)),
      );
      // Leap year February 2028
      expect(
        parser.parseBestExpiryDate('EXP 02/28', now: refNow),
        equals(DateTime(2028, 2, 29)),
      );
      expect(
        parser.parseBestExpiryDate('EXP 20271231', now: refNow),
        equals(DateTime(2027, 12, 31)),
      );
    });

    test('ignores invalid dates and returns null on empty or noisy text', () {
      expect(parser.parseBestExpiryDate('32/13/2027', now: refNow), isNull);
      expect(parser.parseBestExpiryDate('NETTO 250ML BPOM RI', now: refNow), isNull);
      expect(parser.parseBestExpiryDate('', now: refNow), isNull);
    });
  });

  group('BarcodeLookupService', () {
    test('resolves food product from OpenFoodFacts with quantity and category', () async {
      final service = BarcodeLookupService(
        httpGet: (uri) async {
          if (uri.host.contains('openfoodfacts')) {
            return jsonEncode({
              'status': 1,
              'product': {
                'product_name_id': 'Susu UHT Full Cream',
                'brands': 'Ultra Milk, Ultrajaya',
                'categories_tags': ['en:beverages', 'en:dairy'],
                'quantity': '250 ml',
              },
            });
          }
          return null;
        },
      );

      final info = await service.lookupBarcode('8998009010101');
      expect(info, isNotNull);
      expect(info!.name, equals('Susu UHT Full Cream'));
      expect(info.brand, equals('Ultra Milk'));
      expect(info.suggestedCategoryId, equals('cat_food_beverage'));
      expect(info.quantity, equals(250));
      expect(info.unit, equals('ml'));
      expect(info.source, equals('OpenFoodFacts'));
    });

    test('falls back to OpenBeautyFacts when OpenFoodFacts has status 0', () async {
      final service = BarcodeLookupService(
        httpGet: (uri) async {
          if (uri.host.contains('openfoodfacts')) {
            return jsonEncode({'status': 0});
          }
          if (uri.host.contains('openbeautyfacts')) {
            return jsonEncode({
              'status': 1,
              'product': {
                'product_name': 'UV Aqua Rich Watery Essence',
                'brands': 'Biore',
                'categories_tags': ['en:sunscreen', 'en:skincare'],
                'quantity': '50 g',
              },
            });
          }
          return null;
        },
      );

      final info = await service.lookupBarcode('4901301363268');
      expect(info, isNotNull);
      expect(info!.name, equals('UV Aqua Rich Watery Essence'));
      expect(info.brand, equals('Biore'));
      expect(info.suggestedCategoryId, equals('cat_skincare_beauty'));
      expect(info.quantity, equals(50));
      expect(info.unit, equals('g'));
      expect(info.source, equals('OpenBeautyFacts'));
    });

    test('returns null gracefully when offline or request throws', () async {
      final service = BarcodeLookupService(
        httpGet: (_) async => throw Exception('No internet'),
      );

      final info = await service.lookupBarcode('8991234567890');
      expect(info, isNull);
    });
  });
}
