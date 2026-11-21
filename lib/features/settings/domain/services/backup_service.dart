import 'dart:convert';
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:equatable/equatable.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/database/app_database.dart';

class BackupImportResult extends Equatable {
  final int categoriesImported;
  final int productsImported;
  final int eventsImported;
  final int templatesImported;
  final int shoppingItemsImported;

  const BackupImportResult({
    required this.categoriesImported,
    required this.productsImported,
    required this.eventsImported,
    required this.templatesImported,
    required this.shoppingItemsImported,
  });

  @override
  List<Object?> get props => [
        categoriesImported,
        productsImported,
        eventsImported,
        templatesImported,
        shoppingItemsImported,
      ];
}

class BackupExportResult {
  final String jsonContent;
  final String? filePath;

  const BackupExportResult({
    required this.jsonContent,
    this.filePath,
  });
}

/// Local-first JSON backup & restore service for Useva SQLite data.
class BackupService {
  static const int currentBackupVersion = 1;

  final AppDatabase db;

  BackupService(this.db);

  Future<String> exportToJson() async {
    final categories = await db.select(db.categories).get();
    final products = await db.select(db.products).get();
    final events = await db.select(db.productEvents).get();
    final templates = await db.select(db.productTemplates).get();
    final shoppingItems = await db.select(db.shoppingListItems).get();

    final payload = <String, dynamic>{
      'app': 'Useva',
      'backupVersion': currentBackupVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'categories': categories
          .map(
            (c) => {
              'id': c.id,
              'name': c.name,
              'icon': c.icon,
              'isDefault': c.isDefault,
              'createdAt': c.createdAt.toIso8601String(),
            },
          )
          .toList(),
      'products': products
          .map(
            (item) => {
              'id': item.id,
              'name': item.name,
              'brand': item.brand,
              'categoryId': item.categoryId,
              'imagePath': item.imagePath,
              'quantity': item.quantity,
              'unit': item.unit,
              'storageLocation': item.storageLocation,
              'purchaseDate': item.purchaseDate?.toIso8601String(),
              'expiryDate': item.expiryDate?.toIso8601String(),
              'openedDate': item.openedDate?.toIso8601String(),
              'paoValue': item.paoValue,
              'paoUnit': item.paoUnit?.name,
              'notes': item.notes,
              'lifecycleStatus': item.lifecycleStatus.name,
              'purchasePrice': item.purchasePrice,
              'createdAt': item.createdAt.toIso8601String(),
              'updatedAt': item.updatedAt.toIso8601String(),
              'consumedAt': item.consumedAt?.toIso8601String(),
              'discardedAt': item.discardedAt?.toIso8601String(),
              'discardReason': item.discardReason?.name,
            },
          )
          .toList(),
      'productEvents': events
          .map(
            (e) => {
              'id': e.id,
              'productId': e.productId,
              'eventType': e.eventType.name,
              'eventDate': e.eventDate.toIso8601String(),
              'note': e.note,
            },
          )
          .toList(),
      'productTemplates': templates
          .map(
            (t) => {
              'id': t.id,
              'name': t.name,
              'brand': t.brand,
              'categoryId': t.categoryId,
              'imagePath': t.imagePath,
              'unit': t.unit,
              'storageLocation': t.storageLocation,
              'paoValue': t.paoValue,
              'paoUnit': t.paoUnit?.name,
              'createdAt': t.createdAt.toIso8601String(),
              'updatedAt': t.updatedAt.toIso8601String(),
            },
          )
          .toList(),
      'shoppingListItems': shoppingItems
          .map(
            (s) => {
              'id': s.id,
              'name': s.name,
              'brand': s.brand,
              'categoryId': s.categoryId,
              'quantity': s.quantity,
              'unit': s.unit,
              'isChecked': s.isChecked,
              'sourceProductId': s.sourceProductId,
              'createdAt': s.createdAt.toIso8601String(),
            },
          )
          .toList(),
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<BackupExportResult> exportToFile() async {
    final jsonContent = await exportToJson();
    String? savedPath;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final now = DateTime.now();
      final stamp =
          '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}';
      final file = File(p.join(dir.path, 'useva_backup_$stamp.json'));
      await file.writeAsString(jsonContent);
      savedPath = file.path;
    } catch (_) {
      savedPath = null;
    }
    return BackupExportResult(jsonContent: jsonContent, filePath: savedPath);
  }

  DateTime? _parseDate(dynamic value) {
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }

  T? _parseEnum<T extends Enum>(List<T> values, dynamic raw) {
    if (raw is! String) return null;
    for (final v in values) {
      if (v.name == raw) return v;
    }
    return null;
  }

  Future<BackupImportResult> importFromJson(String rawJson) async {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Format JSON cadangan tidak valid.');
    }
    if (decoded['products'] is! List && decoded['categories'] is! List) {
      throw const FormatException(
        'File JSON tidak berisi data cadangan Useva yang valid.',
      );
    }

    int catCount = 0;
    int prodCount = 0;
    int eventCount = 0;
    int templateCount = 0;
    int shoppingCount = 0;

    await db.transaction(() async {
      final categoriesList = (decoded['categories'] as List?) ?? const [];
      for (final raw in categoriesList) {
        if (raw is! Map<String, dynamic>) continue;
        final id = raw['id'] as String?;
        final name = raw['name'] as String?;
        if (id == null || name == null || name.trim().isEmpty) continue;
        await db.into(db.categories).insertOnConflictUpdate(
              CategoriesCompanion(
                id: Value(id),
                name: Value(name.trim()),
                icon: Value(raw['icon'] as String?),
                isDefault: Value((raw['isDefault'] as bool?) ?? false),
                createdAt: Value(_parseDate(raw['createdAt']) ?? DateTime.now()),
              ),
            );
        catCount++;
      }

      final productsList = (decoded['products'] as List?) ?? const [];
      for (final raw in productsList) {
        if (raw is! Map<String, dynamic>) continue;
        final id = raw['id'] as String?;
        final name = raw['name'] as String?;
        final categoryId = raw['categoryId'] as String?;
        if (id == null || name == null || categoryId == null) continue;
        final status = _parseEnum(LifecycleStatus.values, raw['lifecycleStatus']) ??
            LifecycleStatus.stored;
        await db.into(db.products).insertOnConflictUpdate(
              ProductsCompanion(
                id: Value(id),
                name: Value(name),
                brand: Value(raw['brand'] as String?),
                categoryId: Value(categoryId),
                imagePath: Value(raw['imagePath'] as String?),
                quantity: Value((raw['quantity'] as num?)?.toDouble()),
                unit: Value(raw['unit'] as String?),
                storageLocation: Value(raw['storageLocation'] as String?),
                purchaseDate: Value(_parseDate(raw['purchaseDate'])),
                expiryDate: Value(_parseDate(raw['expiryDate'])),
                openedDate: Value(_parseDate(raw['openedDate'])),
                paoValue: Value((raw['paoValue'] as num?)?.toInt()),
                paoUnit: Value(_parseEnum(PaoUnit.values, raw['paoUnit'])),
                notes: Value(raw['notes'] as String?),
                lifecycleStatus: Value(status),
                purchasePrice:
                    Value((raw['purchasePrice'] as num?)?.toDouble()),
                createdAt: Value(_parseDate(raw['createdAt']) ?? DateTime.now()),
                updatedAt: Value(_parseDate(raw['updatedAt']) ?? DateTime.now()),
                consumedAt: Value(_parseDate(raw['consumedAt'])),
                discardedAt: Value(_parseDate(raw['discardedAt'])),
                discardReason: Value(
                  _parseEnum(DiscardReason.values, raw['discardReason']),
                ),
              ),
            );
        prodCount++;
      }

      final eventsList = (decoded['productEvents'] as List?) ?? const [];
      for (final raw in eventsList) {
        if (raw is! Map<String, dynamic>) continue;
        final id = raw['id'] as String?;
        final productId = raw['productId'] as String?;
        final eventType = _parseEnum(EventType.values, raw['eventType']);
        if (id == null || productId == null || eventType == null) continue;
        await db.into(db.productEvents).insertOnConflictUpdate(
              ProductEventsCompanion(
                id: Value(id),
                productId: Value(productId),
                eventType: Value(eventType),
                eventDate: Value(_parseDate(raw['eventDate']) ?? DateTime.now()),
                note: Value(raw['note'] as String?),
              ),
            );
        eventCount++;
      }

      final templatesList = (decoded['productTemplates'] as List?) ?? const [];
      for (final raw in templatesList) {
        if (raw is! Map<String, dynamic>) continue;
        final id = raw['id'] as String?;
        final name = raw['name'] as String?;
        final categoryId = raw['categoryId'] as String?;
        if (id == null || name == null || categoryId == null) continue;
        await db.into(db.productTemplates).insertOnConflictUpdate(
              ProductTemplatesCompanion(
                id: Value(id),
                name: Value(name),
                brand: Value(raw['brand'] as String?),
                categoryId: Value(categoryId),
                imagePath: Value(raw['imagePath'] as String?),
                unit: Value(raw['unit'] as String?),
                storageLocation: Value(raw['storageLocation'] as String?),
                paoValue: Value((raw['paoValue'] as num?)?.toInt()),
                paoUnit: Value(_parseEnum(PaoUnit.values, raw['paoUnit'])),
                createdAt: Value(_parseDate(raw['createdAt']) ?? DateTime.now()),
                updatedAt: Value(_parseDate(raw['updatedAt']) ?? DateTime.now()),
              ),
            );
        templateCount++;
      }

      final shoppingList = (decoded['shoppingListItems'] as List?) ?? const [];
      for (final raw in shoppingList) {
        if (raw is! Map<String, dynamic>) continue;
        final id = raw['id'] as String?;
        final name = raw['name'] as String?;
        final categoryId = raw['categoryId'] as String?;
        if (id == null || name == null || categoryId == null) continue;
        await db.into(db.shoppingListItems).insertOnConflictUpdate(
              ShoppingListItemsCompanion(
                id: Value(id),
                name: Value(name),
                brand: Value(raw['brand'] as String?),
                categoryId: Value(categoryId),
                quantity: Value((raw['quantity'] as num?)?.toDouble()),
                unit: Value(raw['unit'] as String?),
                isChecked: Value((raw['isChecked'] as bool?) ?? false),
                sourceProductId: Value(raw['sourceProductId'] as String?),
                createdAt: Value(_parseDate(raw['createdAt']) ?? DateTime.now()),
              ),
            );
        shoppingCount++;
      }
    });

    return BackupImportResult(
      categoriesImported: catCount,
      productsImported: prodCount,
      eventsImported: eventCount,
      templatesImported: templateCount,
      shoppingItemsImported: shoppingCount,
    );
  }
}

