import 'dart:convert';
import 'dart:io';

import 'package:equatable/equatable.dart';

class BarcodeProductInfo extends Equatable {
  final String barcode;
  final String? name;
  final String? brand;
  final String? suggestedCategoryId;
  final double? quantity;
  final String? unit;
  final String source;

  const BarcodeProductInfo({
    required this.barcode,
    this.name,
    this.brand,
    this.suggestedCategoryId,
    this.quantity,
    this.unit,
    required this.source,
  });

  bool get hasProductDetails =>
      (name != null && name!.trim().isNotEmpty) ||
      (brand != null && brand!.trim().isNotEmpty);

  @override
  List<Object?> get props => [
        barcode,
        name,
        brand,
        suggestedCategoryId,
        quantity,
        unit,
        source,
      ];
}

typedef BarcodeHttpGet = Future<String?> Function(Uri uri);

/// Looks up product metadata (name, brand, category, quantity) by EAN/UPC barcode
/// using OpenFoodFacts and OpenBeautyFacts public APIs. Fails gracefully offline.
class BarcodeLookupService {
  final BarcodeHttpGet _httpGet;

  BarcodeLookupService({BarcodeHttpGet? httpGet})
      : _httpGet = httpGet ?? _defaultHttpGet;

  static const _fields =
      'product_name,product_name_id,brands,categories_tags,quantity';

  Future<BarcodeProductInfo?> lookupBarcode(String rawBarcode) async {
    final barcode = rawBarcode.trim();
    if (barcode.isEmpty) return null;

    final endpoints = [
      (
        source: 'OpenFoodFacts',
        uri: Uri.parse(
          'https://world.openfoodfacts.org/api/v2/product/$barcode.json?fields=$_fields',
        ),
        defaultCategory: 'cat_food_beverage',
      ),
      (
        source: 'OpenBeautyFacts',
        uri: Uri.parse(
          'https://world.openbeautyfacts.org/api/v2/product/$barcode.json?fields=$_fields',
        ),
        defaultCategory: 'cat_skincare_beauty',
      ),
    ];

    for (final endpoint in endpoints) {
      try {
        final body = await _httpGet(endpoint.uri);
        if (body == null || body.isEmpty) continue;

        final decoded = jsonDecode(body);
        if (decoded is! Map<String, dynamic>) continue;
        if (decoded['status'] != 1) continue;

        final product = decoded['product'];
        if (product is! Map<String, dynamic>) continue;

        final nameId = (product['product_name_id'] as String?)?.trim();
        final nameDefault = (product['product_name'] as String?)?.trim();
        final resolvedName = (nameId != null && nameId.isNotEmpty)
            ? nameId
            : (nameDefault != null && nameDefault.isNotEmpty
                ? nameDefault
                : null);

        final rawBrand = (product['brands'] as String?)?.trim();
        final resolvedBrand = (rawBrand != null && rawBrand.isNotEmpty)
            ? rawBrand.split(',').first.trim()
            : null;

        if (resolvedName == null && resolvedBrand == null) continue;

        final tags = (product['categories_tags'] as List?)
                ?.whereType<String>()
                .toList() ??
            const <String>[];
        final categoryId = _mapCategory(tags, endpoint.defaultCategory);

        final (qty, unit) = parseQuantityString(product['quantity'] as String?);

        return BarcodeProductInfo(
          barcode: barcode,
          name: resolvedName,
          brand: resolvedBrand,
          suggestedCategoryId: categoryId,
          quantity: qty,
          unit: unit,
          source: endpoint.source,
        );
      } catch (_) {
        // Network timeout, offline, or malformed JSON — continue gracefully.
      }
    }

    return null;
  }

  static String _mapCategory(List<String> tags, String fallback) {
    final joined = tags.join(' ').toLowerCase();
    if (joined.contains('skincare') ||
        joined.contains('sunscreen') ||
        joined.contains('cosmetic') ||
        joined.contains('serum') ||
        joined.contains('moistur') ||
        joined.contains('makeup') ||
        joined.contains('beauty')) {
      return 'cat_skincare_beauty';
    }
    if (joined.contains('shampoo') ||
        joined.contains('soap') ||
        joined.contains('toothpaste') ||
        joined.contains('deodorant') ||
        joined.contains('body-wash') ||
        joined.contains('hygiene') ||
        joined.contains('personal-care')) {
      return 'cat_personal_care';
    }
    if (joined.contains('detergent') ||
        joined.contains('clean') ||
        joined.contains('dish') ||
        joined.contains('laundry') ||
        joined.contains('household')) {
      return 'cat_household';
    }
    if (joined.contains('beverage') ||
        joined.contains('milk') ||
        joined.contains('snack') ||
        joined.contains('food') ||
        joined.contains('drink') ||
        joined.contains('dairy')) {
      return 'cat_food_beverage';
    }
    return fallback;
  }

  static (double?, String?) parseQuantityString(String? raw) {
    if (raw == null || raw.trim().isEmpty) return (null, null);
    final match = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(ml|l|liter|g|gr|gram|kg|oz|pcs|tab|caps|sachet|pack|btl)?',
      caseSensitive: false,
    ).firstMatch(raw.trim());
    if (match == null) return (null, null);
    final qty = double.tryParse(match.group(1)!.replaceAll(',', '.'));
    final unit = match.group(2)?.toLowerCase();
    return (qty, unit);
  }

  static Future<String?> _defaultHttpGet(Uri uri) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 6);
    try {
      final request = await client
          .getUrl(uri)
          .timeout(const Duration(seconds: 6));
      request.headers.set(HttpHeaders.userAgentHeader, 'Useva/1.0 (Flutter)');
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close().timeout(const Duration(seconds: 6));
      if (response.statusCode != 200) return null;
      return await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 6));
    } finally {
      client.close(force: true);
    }
  }
}
