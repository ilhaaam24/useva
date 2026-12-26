import '../../../products/domain/usecases/decrease_product_quantity.dart';
import '../entities/shopping_list_item.dart';

/// Formats shopping list items into a clean plain-text checklist suitable
/// for WhatsApp, Notes, or OS share sheets.
class ShoppingListShareFormatter {
  const ShoppingListShareFormatter._();

  static String format(List<ShoppingListItem> items) {
    if (items.isEmpty) return '';

    final unchecked = items.where((i) => !i.isChecked).toList();
    final checked = items.where((i) => i.isChecked).toList();

    final buffer = StringBuffer('Useva Shopping List');

    if (unchecked.isNotEmpty) {
      buffer.writeln('\n');
      for (final item in unchecked) {
        buffer.writeln('- [ ] ${_formatItemLine(item)}');
      }
    }

    if (checked.isNotEmpty) {
      buffer.writeln('\nPurchased:');
      for (final item in checked) {
        buffer.writeln('- [x] ${_formatItemLine(item)}');
      }
    }

    return buffer.toString().trimRight();
  }

  static String _formatItemLine(ShoppingListItem item) {
    final parts = <String>[item.name];
    if (item.brand != null && item.brand!.trim().isNotEmpty) {
      parts[0] = '${item.name} (${item.brand!.trim()})';
    }
    if (item.quantity != null) {
      final qty = DecreaseProductQuantity.formatQuantity(item.quantity!);
      final unit = item.unit != null && item.unit!.trim().isNotEmpty
          ? ' ${item.unit!.trim()}'
          : '';
      parts.add('$qty$unit');
    }
    return parts.join(' · ');
  }
}

