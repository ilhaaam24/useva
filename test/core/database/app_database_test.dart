import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:useva/core/database/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    // In-memory sqlite database for testing
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('Database seeds 5 default categories on creation', () async {
    final categories = await db.select(db.categories).get();
    expect(categories.length, equals(5));

    final names = categories.map((c) => c.name).toList();
    expect(names, containsAll([
      'Food & Beverage',
      'Skincare & Beauty',
      'Household',
      'Personal Care',
      'Other',
    ]));
  });

  test('Database seeds default AppSettings on creation', () async {
    final settings = await db.select(db.appSettingsTable).getSingle();
    expect(settings.id, equals('default'));
    expect(settings.notificationsEnabled, isTrue);
    expect(settings.reminderOffsets, equals('[7, 3, 1, 0]'));
    expect(settings.preferredTime, equals('09:00'));
  });
}

