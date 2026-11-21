import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/platform_adaptive.dart';
import '../../domain/entities/category.dart';
import '../bloc/manage_categories_cubit.dart';
import '../bloc/manage_categories_state.dart';

class ManageCategoriesScreen extends StatelessWidget {
  const ManageCategoriesScreen({super.key});

  static const List<({String id, String label, IconData material, IconData cupertino})>
      _iconOptions = [
    (
      id: 'fastfood',
      label: 'Makanan',
      material: Icons.restaurant_outlined,
      cupertino: CupertinoIcons.cart,
    ),
    (
      id: 'spa',
      label: 'Skincare',
      material: Icons.spa_outlined,
      cupertino: CupertinoIcons.sparkles,
    ),
    (
      id: 'home',
      label: 'Rumah',
      material: Icons.home_outlined,
      cupertino: CupertinoIcons.house,
    ),
    (
      id: 'soap',
      label: 'Perawatan',
      material: Icons.soap_outlined,
      cupertino: CupertinoIcons.drop,
    ),
    (
      id: 'medical_services',
      label: 'Kesehatan',
      material: Icons.medical_services_outlined,
      cupertino: CupertinoIcons.heart,
    ),
    (
      id: 'category',
      label: 'Lainnya',
      material: Icons.category_outlined,
      cupertino: CupertinoIcons.tag,
    ),
  ];

  static IconData resolveIcon(BuildContext context, String? iconName) {
    final isApple = PlatformAdaptive.isIOS(context);
    for (final opt in _iconOptions) {
      if (opt.id == iconName) {
        return isApple ? opt.cupertino : opt.material;
      }
    }
    return isApple ? CupertinoIcons.tag : Icons.category_outlined;
  }

  Future<void> _showCategoryDialog(
    BuildContext context, {
    Category? existing,
  }) async {
    final cubit = context.read<ManageCategoriesCubit>();
    final result = await showDialog<({String name, String icon})>(
      context: context,
      builder: (_) => _CategoryFormDialog(existing: existing),
    );
    if (result != null && context.mounted) {
      await cubit.addOrUpdateCategory(
        existing: existing,
        name: result.name,
        icon: result.icon,
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context, Category category) async {
    final cubit = context.read<ManageCategoriesCubit>();
    final confirmed = await PlatformAdaptive.showConfirmationDialog(
      context: context,
      title: 'Hapus Kategori',
      content:
          'Hapus kategori "${category.name}"? Produk yang menggunakan kategori ini akan dipindahkan ke kategori Other.',
      confirmLabel: 'Hapus',
      cancelLabel: 'Batal',
      isDestructive: true,
    );
    if (confirmed && context.mounted) {
      await cubit.removeCustomCategory(category);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isApple = PlatformAdaptive.isIOS(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor =
        isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final subtleColor = isDark ? AppColors.subtleDark : AppColors.subtleLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final primaryText = isDark ? AppColors.offWhite : AppColors.darkCharcoal;
    final mutedText =
        isDark ? AppColors.mutedTextDark : AppColors.mutedTextLight;

    return BlocProvider(
      create: (_) => sl<ManageCategoriesCubit>()..loadCategories(),
      child: Builder(
        builder: (context) {
          return Scaffold(
            key: const Key('manage_categories_screen'),
            appBar: AppBar(
              centerTitle: isApple,
              title: const Text('Kelola Kategori'),
              actions: [
                if (isApple)
                  CupertinoButton(
                    key: const Key('add_category_button'),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    onPressed: () => _showCategoryDialog(context),
                    child: const Icon(CupertinoIcons.plus, size: 22),
                  ),
              ],
            ),
            floatingActionButton: isApple
                ? null
                : FloatingActionButton.extended(
                    key: const Key('add_category_button'),
                    heroTag: 'manage_categories_add_fab',
                    onPressed: () => _showCategoryDialog(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Tambah Kategori'),
                  ),
            body: BlocConsumer<ManageCategoriesCubit, ManageCategoriesState>(
              listener: (context, state) {
                if (state is ManageCategoriesLoaded &&
                    state.feedbackMessage != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(state.feedbackMessage!),
                      backgroundColor: isDark
                          ? AppColors.surfaceDark
                          : AppColors.darkCharcoal,
                    ),
                  );
                }
              },
              builder: (context, state) {
                if (state is ManageCategoriesLoading) {
                  return const Center(
                    child: CircularProgressIndicator.adaptive(),
                  );
                }

                if (state is ManageCategoriesError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(state.message, textAlign: TextAlign.center),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: () => context
                                .read<ManageCategoriesCubit>()
                                .loadCategories(),
                            child: const Text('Muat Ulang'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                if (state is ManageCategoriesLoaded) {
                  return ListView.separated(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      12,
                      16,
                      isApple ? 96 : 88,
                    ),
                    itemCount: state.categories.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final category = state.categories[index];
                      return Material(
                        color: surfaceColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: borderColor, width: 1),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          key: Key('category_item_${category.id}'),
                          leading: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: subtleColor,
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(color: borderColor, width: 1),
                            ),
                            child: Icon(
                              resolveIcon(context, category.icon),
                              size: 19,
                              color: AppColors.primaryBlue,
                            ),
                          ),
                          title: Text(
                            category.name,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: primaryText,
                            ),
                          ),
                          subtitle: Text(
                            category.isDefault
                                ? 'Kategori bawaan'
                                : 'Kategori kustom',
                            style: TextStyle(fontSize: 12, color: mutedText),
                          ),
                          trailing: category.isDefault
                              ? Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: subtleColor,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: borderColor,
                                      width: 1,
                                    ),
                                  ),
                                  child: Text(
                                    'Bawaan',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: mutedText,
                                    ),
                                  ),
                                )
                              : Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      key: Key('edit_category_${category.id}'),
                                      tooltip: 'Edit kategori',
                                      onPressed: () => _showCategoryDialog(
                                        context,
                                        existing: category,
                                      ),
                                      icon: Icon(
                                        isApple
                                            ? CupertinoIcons.pencil
                                            : Icons.edit_outlined,
                                        size: 18,
                                        color: mutedText,
                                      ),
                                    ),
                                    IconButton(
                                      key:
                                          Key('delete_category_${category.id}'),
                                      tooltip: 'Hapus kategori',
                                      onPressed: () =>
                                          _confirmDelete(context, category),
                                      icon: Icon(
                                        isApple
                                            ? CupertinoIcons.trash
                                            : Icons.delete_outline,
                                        size: 18,
                                        color: AppColors.expired,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      );
                    },
                  );
                }

                return const SizedBox.shrink();
              },
            ),
          );
        },
      ),
    );
  }
}

class _CategoryFormDialog extends StatefulWidget {
  final Category? existing;

  const _CategoryFormDialog({this.existing});

  @override
  State<_CategoryFormDialog> createState() => _CategoryFormDialogState();
}

class _CategoryFormDialogState extends State<_CategoryFormDialog> {
  late final TextEditingController _nameController;
  late String _selectedIcon;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _selectedIcon = widget.existing?.icon ?? 'category';
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isApple = PlatformAdaptive.isIOS(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final subtleColor = isDark ? AppColors.subtleDark : AppColors.subtleLight;

    return AlertDialog(
      title: Text(
        widget.existing != null ? 'Edit Kategori' : 'Tambah Kategori',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const Key('category_name_input'),
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Nama Kategori *',
                hintText: 'Misal: Obat & Vitamin',
                errorText: _errorText,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onChanged: (_) {
                if (_errorText != null) setState(() => _errorText = null);
              },
            ),
            const SizedBox(height: 14),
            Text(
              'Pilih Ikon',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color:
                    isDark ? AppColors.mutedTextDark : AppColors.mutedTextLight,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ManageCategoriesScreen._iconOptions.map((opt) {
                final isSelected = _selectedIcon == opt.id;
                return ChoiceChip(
                  key: Key('category_icon_${opt.id}'),
                  avatar: Icon(
                    isApple ? opt.cupertino : opt.material,
                    size: 16,
                    color: isSelected
                        ? Colors.white
                        : (isDark
                            ? AppColors.offWhite
                            : AppColors.darkCharcoal),
                  ),
                  label: Text(opt.label),
                  selected: isSelected,
                  showCheckmark: false,
                  backgroundColor: subtleColor,
                  selectedColor: AppColors.primaryBlue,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(
                      color: isSelected ? AppColors.primaryBlue : borderColor,
                      width: 1,
                    ),
                  ),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected
                        ? Colors.white
                        : (isDark
                            ? AppColors.offWhite
                            : AppColors.darkCharcoal),
                  ),
                  onSelected: (_) => setState(() => _selectedIcon = opt.id),
                );
              }).toList(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('confirm_save_category_button'),
          onPressed: () {
            final trimmed = _nameController.text.trim();
            if (trimmed.isEmpty) {
              setState(() => _errorText = 'Nama kategori wajib diisi');
              return;
            }
            Navigator.of(context).pop((name: trimmed, icon: _selectedIcon));
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

