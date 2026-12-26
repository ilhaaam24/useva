import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:useva/core/constants/enums.dart';
import 'package:useva/core/services/home_widget_sync_service.dart';
import 'package:useva/features/dashboard/domain/entities/dashboard_product_item.dart';
import 'package:useva/features/history/domain/services/history_analytics_service.dart';
import 'package:useva/features/history/presentation/widgets/history_insights_card.dart';
import 'package:useva/features/products/domain/entities/product.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  final now = DateTime(2026, 6, 10);

  Product makeProduct({
    required String id,
    required String name,
    required String categoryId,
    required LifecycleStatus status,
    double? price,
  }) {
    return Product(
      id: id,
      name: name,
      categoryId: categoryId,
      lifecycleStatus: status,
      purchasePrice: price,
      createdAt: now,
      updatedAt: now,
    );
  }

  group('HistoryAnalyticsService & HistoryInsightsCard', () {
    test('computes efficiency, consumed/discarded values, and top wasted category', () {
      const service = HistoryAnalyticsService();
      final products = [
        makeProduct(
          id: '1',
          name: 'Sunscreen',
          categoryId: 'cat_skincare_beauty',
          status: LifecycleStatus.consumed,
          price: 65000,
        ),
        makeProduct(
          id: '2',
          name: 'Susu UHT',
          categoryId: 'cat_food_beverage',
          status: LifecycleStatus.consumed,
          price: 20000,
        ),
        makeProduct(
          id: '3',
          name: 'Yogurt',
          categoryId: 'cat_food_beverage',
          status: LifecycleStatus.discarded,
          price: 30000,
        ),
      ];

      final insights = service.compute(products);
      expect(insights.totalConsumed, equals(2));
      expect(insights.totalDiscarded, equals(1));
      expect(insights.usageEfficiencyPercent, equals(67));
      expect(insights.totalConsumedValue, equals(85000));
      expect(insights.totalDiscardedValue, equals(30000));
      expect(insights.topWastedCategoryId, equals('cat_food_beverage'));
      expect(insights.topWastedCategoryCount, equals(1));
    });

    testWidgets('HistoryInsightsCard renders efficiency and waste values', (tester) async {
      const insights = HistoryInsights(
        totalConsumed: 2,
        totalDiscarded: 1,
        totalConsumedValue: 85000,
        totalDiscardedValue: 30000,
        topWastedCategoryId: 'cat_food_beverage',
        topWastedCategoryCount: 1,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: HistoryInsightsCard(
              insights: insights,
              topWastedCategoryName: 'Food & Beverage',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Usage Summary'), findsOneWidget);
      expect(find.text('67% Used'), findsOneWidget);
      expect(find.text('Rp 85.000'), findsOneWidget);
      expect(find.text('Rp 30.000'), findsOneWidget);
      expect(
        find.text('Most discarded: Food & Beverage (1)'),
        findsOneWidget,
      );
    });
  });

  group('HomeWidgetSyncService', () {
    test('saves top urgent items and triggers native widget update', () async {
      final saved = <String, dynamic>{};
      var updateCalls = 0;

      final syncService = HomeWidgetSyncService(
        saveData: (key, value) async {
          saved[key] = value;
          return true;
        },
        updateWidget: () async {
          updateCalls++;
          return true;
        },
      );

      final urgentProduct = makeProduct(
        id: 'p1',
        name: 'Susu Segar',
        categoryId: 'cat_food_beverage',
        status: LifecycleStatus.inUse,
      );

      final item = DashboardProductItem(
        product: urgentProduct,
        relevantDate: now,
        relevantDateType: ReminderDateType.expiry,
        dateStatus: ProductDateStatus.expiringToday,
        statusLabel: 'EXP hari ini',
        daysRemaining: 0,
      );

      await syncService.syncPriorityProducts([item]);

      expect(saved['widget_title'], equals('Use First'));
      expect(saved['widget_urgent_count'], equals(1));
      expect(saved['widget_item_1_name'], equals('Susu Segar'));
      expect(saved['widget_item_1_status'], equals('EXP hari ini'));
      expect(saved['widget_item_2_name'], equals(''));
      expect(updateCalls, equals(1));
    });
  });
}
