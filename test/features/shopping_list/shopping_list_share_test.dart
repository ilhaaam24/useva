import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:useva/core/database/app_database.dart';
import 'package:useva/core/di/injection_container.dart' as di;
import 'package:useva/core/theme/app_theme.dart';
import 'package:useva/features/shopping_list/domain/entities/shopping_list_item.dart';
import 'package:useva/features/shopping_list/domain/services/shopping_list_share_formatter.dart';
import 'package:useva/features/shopping_list/domain/usecases/add_to_shopping_list.dart';
import 'package:useva/features/shopping_list/presentation/screens/shopping_list_screen.dart';

void main() {
  group('ShoppingListShareFormatter', () {
    test('returns empty string for empty list', () {
      expect(ShoppingListShareFormatter.format(const []), isEmpty);
    });

    test('formats unchecked and checked items into clean WhatsApp checklist', () {
      final now = DateTime(2026, 11, 22);
      final items = [
        ShoppingListItem(
          id: '1',
          name: 'Susu UHT',
          brand: 'Ultra Milk',
          categoryId: 'cat_food_beverage',
          quantity: 2,
          unit: 'kotak',
          isChecked: false,
          createdAt: now,
        ),
        ShoppingListItem(
          id: '2',
          name: 'Sunscreen',
          categoryId: 'cat_skincare_beauty',
          isChecked: true,
          createdAt: now,
        ),
      ];

      final formatted = ShoppingListShareFormatter.format(items);
      expect(formatted, contains('Useva Shopping List'));
      expect(formatted, contains('- [ ] Susu UHT (Ultra Milk) · 2 kotak'));
      expect(formatted, contains('Purchased:'));
      expect(formatted, contains('- [x] Sunscreen'));
    });
  });

  group('ShoppingListScreen share sheet', () {
    late AppDatabase testDb;

    setUp(() async {
      await di.sl.reset();
      testDb = AppDatabase(NativeDatabase.memory());
      di.sl.registerLazySingleton<AppDatabase>(() => testDb);
      await di.init();
    });

    tearDown(() async {
      await testDb.close();
      await di.sl.reset();
    });

    testWidgets('opens share sheet with checklist preview and copies text', (
      tester,
    ) async {
      String? copiedText;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copiedText = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        );
      });

      await di.sl<AddToShoppingList>()(
        name: 'Kopi Bubuk',
        brand: 'Kapal Api',
        categoryId: 'cat_food_beverage',
        quantity: 1,
        unit: 'bungkus',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ShoppingListScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final shareBtn = find.byKey(const Key('shopping_share_button'));
      expect(shareBtn, findsOneWidget);

      await tester.tap(shareBtn);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('shopping_share_sheet')), findsOneWidget);
      expect(
        find.textContaining('- [ ] Kopi Bubuk (Kapal Api) · 1 bungkus'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('shopping_copy_text_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('shopping_share_sheet')), findsNothing);
      expect(find.text('Shopping list copied.'), findsOneWidget);
      expect(copiedText, contains('Useva Shopping List'));
      expect(copiedText, contains('- [ ] Kopi Bubuk (Kapal Api) · 1 bungkus'));

      // Flush Drift stream cleanup timers
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 4));
      await tester.pump();
    });
  });
}
