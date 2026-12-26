import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/core/theme/app_theme.dart';
import 'package:useva/features/products/domain/entities/product.dart';
import 'package:useva/features/products/domain/services/date_calculation_service.dart';
import 'package:useva/features/products/presentation/widgets/product_countdown_bar.dart';

void main() {
  Widget wrap(Widget child, {ThemeData? theme}) {
    return MaterialApp(
      theme: theme ?? AppTheme.lightTheme,
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    );
  }

  group('ProductCountdownBar', () {
    testWidgets('shows accurate elapsed percentage for EXP product', (
      tester,
    ) async {
      final product = Product(
        id: 'p_exp',
        name: 'Susu Almond',
        categoryId: 'cat_food_beverage',
        purchaseDate: DateTime(2026, 11, 1),
        expiryDate: DateTime(2026, 11, 21),
        lifecycleStatus: LifecycleStatus.stored,
        createdAt: DateTime(2026, 11, 1),
        updatedAt: DateTime(2026, 11, 1),
      );
      final relevantInfo = RelevantDateInfo(
        date: DateTime(2026, 11, 21),
        type: ReminderDateType.expiry,
      );

      await tester.pumpWidget(
        wrap(
          ProductCountdownBar(
            product: product,
            relevantInfo: relevantInfo,
            status: ProductDateStatus.ok,
            now: DateTime(2026, 11, 11), // 10 of 20 days = 50%
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('product_detail_countdown_bar')),
        findsOneWidget,
      );
      expect(find.textContaining('50% elapsed'), findsOneWidget);
      expect(find.textContaining('Purchased '), findsOneWidget);
      expect(find.textContaining('EXP '), findsOneWidget);
    });

    testWidgets('uses openedDate as start for PAO countdown in dark mode', (
      tester,
    ) async {
      final product = Product(
        id: 'p_pao',
        name: 'Serum Niacinamide',
        categoryId: 'cat_skincare_beauty',
        openedDate: DateTime(2026, 10, 1),
        paoValue: 2,
        paoUnit: PaoUnit.month,
        lifecycleStatus: LifecycleStatus.inUse,
        createdAt: DateTime(2026, 9, 15),
        updatedAt: DateTime(2026, 10, 1),
      );
      final relevantInfo = RelevantDateInfo(
        date: DateTime(2026, 12, 1), // 61 days from Oct 1
        type: ReminderDateType.pao,
      );

      await tester.pumpWidget(
        wrap(
          ProductCountdownBar(
            product: product,
            relevantInfo: relevantInfo,
            status: ProductDateStatus.expiringSoon,
            now: DateTime(2026, 11, 15), // 45 of 61 days = 74%
          ),
          theme: AppTheme.darkTheme,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('74% elapsed'), findsOneWidget);
      expect(find.textContaining('Opened '), findsOneWidget);
      expect(find.textContaining('PAO '), findsOneWidget);
    });

    testWidgets('clamps overdue product progress to 100%', (tester) async {
      final product = Product(
        id: 'p_overdue',
        name: 'Yogurt Plain',
        categoryId: 'cat_food_beverage',
        purchaseDate: DateTime(2026, 10, 1),
        expiryDate: DateTime(2026, 10, 15),
        lifecycleStatus: LifecycleStatus.inUse,
        createdAt: DateTime(2026, 10, 1),
        updatedAt: DateTime(2026, 10, 1),
      );
      final relevantInfo = RelevantDateInfo(
        date: DateTime(2026, 10, 15),
        type: ReminderDateType.expiry,
      );

      await tester.pumpWidget(
        wrap(
          ProductCountdownBar(
            product: product,
            relevantInfo: relevantInfo,
            status: ProductDateStatus.expired,
            now: DateTime(2026, 11, 20),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('100% elapsed'), findsOneWidget);
    });
  });
}
