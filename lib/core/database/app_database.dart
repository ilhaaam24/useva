import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../constants/enums.dart';
import 'tables/app_settings_table.dart';
import 'tables/categories_table.dart';
import 'tables/product_events_table.dart';
import 'tables/product_templates_table.dart';
import 'tables/products_table.dart';
import 'tables/reminder_settings_table.dart';
import 'tables/shopping_list_items_table.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Categories,
    Products,
    ProductEvents,
    ReminderSettings,
    AppSettingsTable,
    ProductTemplates,
    ShoppingListItems,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 7;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await m.addColumn(
              appSettingsTable,
              appSettingsTable.hasSeenOnboarding,
            );
          }
          if (from < 3) {
            await m.createTable(productTemplates);
          }
          if (from < 4) {
            await m.addColumn(products, products.discardReason);
          }
          if (from < 5) {
            await m.createTable(shoppingListItems);
          }
          if (from < 6) {
            await m.addColumn(
              appSettingsTable,
              appSettingsTable.expRemindersEnabled,
            );
            await m.addColumn(
              appSettingsTable,
              appSettingsTable.paoRemindersEnabled,
            );
          }
          if (from < 7) {
            await m.addColumn(appSettingsTable, appSettingsTable.themeMode);
          }
        },
        onCreate: (Migrator m) async {
          await m.createAll();

          // Seed default categories (PRD 8.2 & Sprint Task 1.8)
          final defaultCategories = [
            CategoriesCompanion.insert(
              id: 'cat_food_beverage',
              name: 'Food & Beverage',
              icon: const Value('fastfood'),
              isDefault: const Value(true),
            ),
            CategoriesCompanion.insert(
              id: 'cat_skincare_beauty',
              name: 'Skincare & Beauty',
              icon: const Value('spa'),
              isDefault: const Value(true),
            ),
            CategoriesCompanion.insert(
              id: 'cat_household',
              name: 'Household',
              icon: const Value('home'),
              isDefault: const Value(true),
            ),
            CategoriesCompanion.insert(
              id: 'cat_personal_care',
              name: 'Personal Care',
              icon: const Value('soap'),
              isDefault: const Value(true),
            ),
            CategoriesCompanion.insert(
              id: 'cat_other',
              name: 'Other',
              icon: const Value('category'),
              isDefault: const Value(true),
            ),
          ];

          for (final category in defaultCategories) {
            await into(categories).insert(category);
          }

          // Seed default app settings (PRD 8.5 & Sprint Task 1.9)
          await into(appSettingsTable).insert(
            AppSettingsTableCompanion.insert(
              id: 'default',
              notificationsEnabled: const Value(true),
              reminderOffsets: const Value('[7, 3, 1, 0]'),
              preferredTime: const Value('09:00'),
            ),
          );
        },
        beforeOpen: (details) async {
          if (details.wasCreated) return;
          final cols = await customSelect(
            'PRAGMA table_info(app_settings_table)',
          ).get();
          final hasThemeMode = cols.any(
            (row) => row.read<String>('name') == 'theme_mode',
          );
          if (!hasThemeMode) {
            await customStatement(
              "ALTER TABLE app_settings_table ADD COLUMN theme_mode TEXT NOT NULL DEFAULT 'system'",
            );
          }
        },
      );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'useva.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}

