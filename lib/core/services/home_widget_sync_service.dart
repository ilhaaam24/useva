import 'package:home_widget/home_widget.dart';
import '../../features/dashboard/domain/entities/dashboard_product_item.dart';

typedef HomeWidgetSaveData = Future<bool?> Function(String id, dynamic data);
typedef HomeWidgetUpdateTrigger = Future<bool?> Function();

/// Synchronizes the top 3 "Pakai Duluan" (Use First) products to native
/// Home Screen widgets (Android AppWidget & iOS WidgetKit via home_widget).
class HomeWidgetSyncService {
  static const String androidProviderName = 'UsevaWidgetProvider';
  static const String iosWidgetName = 'UsevaWidget';

  final HomeWidgetSaveData _saveData;
  final HomeWidgetUpdateTrigger _updateWidget;

  HomeWidgetSyncService({
    HomeWidgetSaveData? saveData,
    HomeWidgetUpdateTrigger? updateWidget,
  })  : _saveData = saveData ?? _defaultSaveData,
        _updateWidget = updateWidget ?? _defaultUpdateWidget;

  static Future<bool?> _defaultSaveData(String id, dynamic data) {
    return HomeWidget.saveWidgetData(id, data);
  }

  static Future<bool?> _defaultUpdateWidget() {
    return HomeWidget.updateWidget(
      androidName: androidProviderName,
      iOSName: iosWidgetName,
    );
  }

  Future<void> syncPriorityProducts(List<DashboardProductItem> allActiveItems) async {
    try {
      final urgentItems = allActiveItems
          .where((item) => item.needsImmediateAttention)
          .toList();
      final displayItems = urgentItems.isNotEmpty
          ? urgentItems.take(3).toList()
          : allActiveItems.take(3).toList();

      await _saveData('widget_title', 'Use First');
      await _saveData('widget_urgent_count', urgentItems.length);
      await _saveData('widget_item_count', displayItems.length);
      await _saveData(
        'widget_subtitle',
        urgentItems.isNotEmpty
            ? '${urgentItems.length} ${urgentItems.length == 1 ? 'product needs' : 'products need'} attention'
            : (displayItems.isNotEmpty
                ? 'All products are safe'
                : 'No active products yet'),
      );

      for (var i = 0; i < 3; i++) {
        final idx = i + 1;
        if (i < displayItems.length) {
          final item = displayItems[i];
          await _saveData('widget_item_${idx}_name', item.product.name);
          await _saveData('widget_item_${idx}_status', item.statusLabel);
        } else {
          await _saveData('widget_item_${idx}_name', '');
          await _saveData('widget_item_${idx}_status', '');
        }
      }

      await _updateWidget();
    } catch (_) {
      // Safely ignore platform errors in headless/test/unsupported environments
    }
  }
}
