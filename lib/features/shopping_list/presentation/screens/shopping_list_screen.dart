import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/platform_adaptive.dart';
import '../../../../core/widgets/ios_surface.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../products/domain/usecases/decrease_product_quantity.dart';
import '../../domain/entities/shopping_list_item.dart';
import '../../domain/services/shopping_list_share_formatter.dart';
import '../bloc/shopping_list_cubit.dart';
import '../bloc/shopping_list_state.dart';

class ShoppingListScreen extends StatelessWidget {
  const ShoppingListScreen({super.key});

  Future<void> _showAddItemDialog(
    BuildContext context,
    List<Category> categories,
  ) async {
    final cubit = context.read<ShoppingListCubit>();
    final result = await showDialog<_NewShoppingItemInput>(
      context: context,
      builder: (_) => _AddShoppingItemDialog(categories: categories),
    );

    if (result != null && context.mounted) {
      await cubit.addManualItem(
        name: result.name,
        categoryId: result.categoryId,
        brand: result.brand,
        quantity: result.quantity,
        unit: result.unit,
      );
    }
  }

  Future<void> _showShareSheet(
    BuildContext context,
    List<ShoppingListItem> items,
  ) async {
    final text = ShoppingListShareFormatter.format(items);
    if (text.isEmpty) return;

    final isApple = PlatformAdaptive.isIOS(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark
        ? AppColors.surfaceDark
        : AppColors.surfaceLight;
    final subtleColor = isDark ? AppColors.subtleDark : AppColors.subtleLight;
    final primaryText = isDark ? AppColors.offWhite : AppColors.darkCharcoal;
    final mutedText = isDark
        ? AppColors.mutedTextDark
        : AppColors.mutedTextLight;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Container(
          key: const Key('shopping_share_sheet'),
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            14,
            20,
            MediaQuery.of(sheetCtx).padding.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.borderDark
                        : AppColors.borderLight,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Share Shopping List',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: primaryText,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                constraints: const BoxConstraints(maxHeight: 240),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: subtleColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    text,
                    key: const Key('shopping_share_preview'),
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: primaryText,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      key: const Key('shopping_copy_text_button'),
                      style: FilledButton.styleFrom(
                        backgroundColor: subtleColor,
                        foregroundColor: primaryText,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () async {
                        if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                        try {
                          await Clipboard.setData(ClipboardData(text: text));
                        } catch (_) {}
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text('Shopping list copied.'),
                              backgroundColor: isDark
                                  ? AppColors.surfaceDark
                                  : AppColors.darkCharcoal,
                            ),
                          );
                        }
                      },
                      icon: Icon(
                        isApple
                            ? CupertinoIcons.doc_on_clipboard
                            : Icons.copy_outlined,
                        size: 18,
                      ),
                      label: const Text(
                        'Copy',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      key: const Key('shopping_share_native_button'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () async {
                        if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                        try {
                          await SharePlus.instance.share(
                            ShareParams(
                              text: text,
                              subject: 'Useva Shopping List',
                            ),
                          );
                        } catch (_) {
                          await Clipboard.setData(ClipboardData(text: text));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Shopping list copied to clipboard.',
                                  style: TextStyle(color: mutedText),
                                ),
                              ),
                            );
                          }
                        }
                      },
                      icon: Icon(
                        isApple ? CupertinoIcons.share : Icons.share_outlined,
                        size: 18,
                      ),
                      label: const Text(
                        'Share',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isApple = PlatformAdaptive.isIOS(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocProvider(
      create: (_) => sl<ShoppingListCubit>()..loadShoppingList(),
      child: BlocBuilder<ShoppingListCubit, ShoppingListState>(
        builder: (context, state) {
          final categories = state is ShoppingListLoaded
              ? state.categories
              : (state is ShoppingListEmpty ? state.categories : <Category>[]);
          final shareableItems = state is ShoppingListLoaded
              ? state.items
              : <ShoppingListItem>[];

          return Scaffold(
            appBar: AppBar(
              centerTitle: false,
              title: const Text(
                'Shopping List',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
              ),
              actions: [
                if (shareableItems.isNotEmpty)
                  IosHeaderAction(
                    key: const Key('shopping_share_button'),
                    tooltip: 'Share Shopping List',
                    icon: isApple ? CupertinoIcons.share : Icons.share_outlined,
                    onPressed: () => _showShareSheet(context, shareableItems),
                  ),
                if (isApple)
                  IosHeaderAction(
                    key: const Key('shopping_add_item_button'),
                    tooltip: 'Add Item',
                    icon: CupertinoIcons.plus,
                    isProminent: true,
                    onPressed: () => _showAddItemDialog(context, categories),
                  ),
                const SizedBox(width: 12),
              ],
            ),
            floatingActionButton: isApple
                ? null
                : FloatingActionButton.extended(
                    key: const Key('shopping_add_item_button'),
                    heroTag: 'shopping_list_add_fab',
                    onPressed: () => _showAddItemDialog(context, categories),
                    icon: const Icon(Icons.add),
                    label: const Text('Add Item'),
                  ),
            body: _buildBody(
              context,
              state: state,
              categories: categories,
              isApple: isApple,
              isDark: isDark,
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody(
    BuildContext context, {
    required ShoppingListState state,
    required List<Category> categories,
    required bool isApple,
    required bool isDark,
  }) {
    if (state is ShoppingListLoading) {
      return const Center(child: CircularProgressIndicator.adaptive());
    }

    if (state is ShoppingListError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isApple
                    ? CupertinoIcons.exclamationmark_triangle
                    : Icons.error_outline,
                size: 44,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: 12),
              Text(state.message, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () =>
                    context.read<ShoppingListCubit>().loadShoppingList(),
                child: const Text('Reload'),
              ),
            ],
          ),
        ),
      );
    }

    if (state is ShoppingListEmpty) {
      return Center(
        key: const Key('shopping_list_empty_state'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.surfaceDark
                      : AppColors.surfaceLight,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDark
                        ? AppColors.borderDark
                        : AppColors.borderLight,
                    width: 0.5,
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(
                  isApple ? CupertinoIcons.cart : Icons.shopping_cart_outlined,
                  size: 26,
                  color: isDark
                      ? AppColors.mutedTextDark
                      : AppColors.mutedTextLight,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Shopping List Empty',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                key: const Key('shopping_empty_add_button'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  shape: const StadiumBorder(),
                ),
                onPressed: () => _showAddItemDialog(context, categories),
                icon: Icon(isApple ? CupertinoIcons.plus : Icons.add, size: 18),
                label: const Text(
                  'Add Item',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (state is ShoppingListLoaded) {
      final unchecked = state.uncheckedItems;
      final checked = state.checkedItems;

      return RefreshIndicator.adaptive(
        onRefresh: () => context.read<ShoppingListCubit>().loadShoppingList(),
        child: ListView(
          padding: EdgeInsets.fromLTRB(16, 12, 16, isApple ? 104 : 96),
          children: [
            if (unchecked.isNotEmpty) ...[
              _buildSectionHeader(
                title: 'To Buy',
                count: unchecked.length,
                isDark: isDark,
              ),
              const SizedBox(height: 8),
              ...unchecked.map(
                (item) => _buildShoppingItemTile(
                  context,
                  item: item,
                  category: state.categoriesMap[item.categoryId],
                  isApple: isApple,
                  isDark: isDark,
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (checked.isNotEmpty) ...[
              _buildSectionHeader(
                title: 'Purchased',
                count: checked.length,
                isDark: isDark,
              ),
              const SizedBox(height: 8),
              ...checked.map(
                (item) => _buildShoppingItemTile(
                  context,
                  item: item,
                  category: state.categoriesMap[item.categoryId],
                  isApple: isApple,
                  isDark: isDark,
                ),
              ),
            ],
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildSectionHeader({
    required String title,
    required int count,
    required bool isDark,
  }) {
    return Row(
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: isDark ? AppColors.offWhite : AppColors.darkCharcoal,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '$count',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: isDark
                  ? AppColors.mutedTextDark
                  : AppColors.mutedTextLight,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildShoppingItemTile(
    BuildContext context, {
    required ShoppingListItem item,
    required Category? category,
    required bool isApple,
    required bool isDark,
  }) {
    final surfaceColor = isDark
        ? AppColors.surfaceDark
        : AppColors.surfaceLight;
    final subtleColor = isDark ? AppColors.subtleDark : AppColors.subtleLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final primaryText = isDark ? AppColors.offWhite : AppColors.darkCharcoal;
    final mutedText = isDark
        ? AppColors.mutedTextDark
        : AppColors.mutedTextLight;

    final qtyLabel = item.quantity != null
        ? '${DecreaseProductQuantity.formatQuantity(item.quantity!)}${item.unit != null && item.unit!.isNotEmpty ? " ${item.unit}" : ""}'
        : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Dismissible(
        key: Key('shopping_dismiss_${item.id}'),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF7F1D1D) : const Color(0xFFDC2626),
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Icon(Icons.delete_outline, color: Colors.white),
        ),
        onDismissed: (_) {
          context.read<ShoppingListCubit>().deleteItem(item.id);
        },
        child: Material(
          color: item.isChecked ? subtleColor : surfaceColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  context.read<ShoppingListCubit>().toggleItem(item);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Checkbox(
                        key: Key('shopping_checkbox_${item.id}'),
                        value: item.isChecked,
                        activeColor: AppColors.primaryBlue,
                        onChanged: (_) {
                          HapticFeedback.selectionClick();
                          context.read<ShoppingListCubit>().toggleItem(item);
                        },
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                decoration: item.isChecked
                                    ? TextDecoration.lineThrough
                                    : null,
                                color: item.isChecked ? mutedText : primaryText,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              [
                                if (item.brand != null &&
                                    item.brand!.isNotEmpty)
                                  item.brand!,
                                category?.name ?? 'Other',
                                ?qtyLabel,
                              ].join(' · '),
                              style: TextStyle(fontSize: 12, color: mutedText),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        key: Key('shopping_delete_${item.id}'),
                        tooltip: 'Delete item',
                        onPressed: () => context
                            .read<ShoppingListCubit>()
                            .deleteItem(item.id),
                        icon: Icon(
                          isApple ? CupertinoIcons.trash : Icons.delete_outline,
                          size: 18,
                          color: mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (item.isChecked) ...[
                Divider(height: 1, thickness: 1, color: borderColor),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                  child: FilledButton.icon(
                    key: Key('create_product_from_shopping_${item.id}'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () {
                      context.push(AppRouter.addProduct, extra: item);
                    },
                    icon: Icon(
                      isApple
                          ? CupertinoIcons.plus_circle
                          : Icons.add_box_outlined,
                      size: 17,
                    ),
                    label: const Text(
                      'Create New Product',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NewShoppingItemInput {
  final String name;
  final String categoryId;
  final String? brand;
  final double? quantity;
  final String? unit;

  const _NewShoppingItemInput({
    required this.name,
    required this.categoryId,
    this.brand,
    this.quantity,
    this.unit,
  });
}

class _AddShoppingItemDialog extends StatefulWidget {
  final List<Category> categories;

  const _AddShoppingItemDialog({required this.categories});

  @override
  State<_AddShoppingItemDialog> createState() => _AddShoppingItemDialogState();
}

class _AddShoppingItemDialogState extends State<_AddShoppingItemDialog> {
  final _nameController = TextEditingController();
  final _brandController = TextEditingController();
  final _qtyController = TextEditingController();
  final _unitController = TextEditingController();
  String? _selectedCategoryId;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    if (widget.categories.isNotEmpty) {
      _selectedCategoryId = widget.categories.first.id;
    } else {
      _selectedCategoryId = 'cat_other';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _qtyController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Shopping Item'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const Key('shopping_item_name_input'),
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Product Name *',
                hintText: 'e.g. UHT Milk, Sunscreen',
                errorText: _errorText,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onChanged: (_) {
                if (_errorText != null) setState(() => _errorText = null);
              },
            ),
            const SizedBox(height: 12),
            if (widget.categories.isNotEmpty) ...[
              DropdownButtonFormField<String>(
                key: const Key('shopping_item_category_dropdown'),
                initialValue: _selectedCategoryId,
                decoration: InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                items: widget.categories
                    .map(
                      (c) => DropdownMenuItem(value: c.id, child: Text(c.name)),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedCategoryId = val);
                },
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              key: const Key('shopping_item_brand_input'),
              controller: _brandController,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Brand (Optional)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('shopping_item_qty_input'),
                    controller: _qtyController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Quantity',
                      hintText: '1',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    key: const Key('shopping_item_unit_input'),
                    controller: _unitController,
                    decoration: InputDecoration(
                      labelText: 'Unit',
                      hintText: 'pcs, ml',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('confirm_add_shopping_item_button'),
          onPressed: () {
            final name = _nameController.text.trim();
            if (name.isEmpty) {
              setState(() => _errorText = 'Product name is required');
              return;
            }
            final qty = double.tryParse(
              _qtyController.text.trim().replaceAll(',', '.'),
            );
            Navigator.of(context).pop(
              _NewShoppingItemInput(
                name: name,
                categoryId: _selectedCategoryId ?? 'cat_other',
                brand: _brandController.text.trim(),
                quantity: qty,
                unit: _unitController.text.trim(),
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
