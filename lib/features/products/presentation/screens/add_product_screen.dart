import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/services/image_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/platform_adaptive.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../categories/domain/usecases/get_categories.dart';
import '../../../shopping_list/domain/entities/shopping_list_item.dart';
import '../../../shopping_list/domain/usecases/remove_shopping_item.dart';
import '../../../templates/domain/entities/product_template.dart';
import '../../../templates/presentation/bloc/template_list_cubit.dart';
import '../../../templates/presentation/widgets/template_list_sheet.dart';
import '../../domain/services/date_calculation_service.dart';
import '../../domain/usecases/decrease_product_quantity.dart';
import '../bloc/add_product_cubit.dart';
import '../bloc/add_product_state.dart';
import '../widgets/pao_info_button.dart';

class AddProductScreen extends StatefulWidget {
  final ProductTemplate? initialTemplate;
  final ShoppingListItem? initialShoppingItem;

  const AddProductScreen({
    super.key,
    this.initialTemplate,
    this.initialShoppingItem,
  });

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _brandController = TextEditingController();
  final _quantityController = TextEditingController();
  final _unitController = TextEditingController();
  final _locationController = TextEditingController();
  final _priceController = TextEditingController();
  final _paoValueController = TextEditingController();
  final _notesController = TextEditingController();

  String? _selectedCategoryId;
  PaoUnit _selectedPaoUnit = PaoUnit.month;

  DateTime? _purchaseDate;
  DateTime? _expiryDate;
  DateTime? _openedDate;
  String? _imagePath;
  ProductTemplate? _appliedTemplate;
  ShoppingListItem? _appliedShoppingItem;

  List<Category> _categories = [];
  bool _isLoadingCategories = true;

  final _dateFormatter = DateFormat('dd MMM yyyy');

  @override
  void initState() {
    super.initState();
    if (widget.initialTemplate != null) {
      _applyTemplateFields(widget.initialTemplate!);
    } else if (widget.initialShoppingItem != null) {
      _applyShoppingItemFields(widget.initialShoppingItem!);
    }
    _loadCategories();
  }

  void _applyShoppingItemFields(ShoppingListItem item) {
    _appliedShoppingItem = item;
    _appliedTemplate = null;
    _nameController.text = item.name;
    _brandController.text = item.brand ?? '';
    _selectedCategoryId = item.categoryId;
    if (item.quantity != null) {
      _quantityController.text =
          DecreaseProductQuantity.formatQuantity(item.quantity!);
    }
    _unitController.text = item.unit ?? '';
    _purchaseDate = null;
    _expiryDate = null;
    _openedDate = null;
  }

  void _applyTemplateFields(ProductTemplate template) {
    _appliedTemplate = template;
    _appliedShoppingItem = null;
    _nameController.text = template.name;
    _brandController.text = template.brand ?? '';
    _selectedCategoryId = template.categoryId;
    _imagePath = template.imagePath;
    _unitController.text = template.unit ?? '';
    _locationController.text = template.storageLocation ?? '';
    _paoValueController.text = template.paoValue?.toString() ?? '';
    _selectedPaoUnit = template.paoUnit ?? PaoUnit.month;
    // Dates must be filled or confirmed fresh for the new product instance
    _purchaseDate = null;
    _expiryDate = null;
    _openedDate = null;
  }

  Future<void> _pickTemplate() async {
    final selected = await showTemplateListSheet(context: context);
    if (selected != null && mounted) {
      setState(() {
        _applyTemplateFields(selected);
        if (_categories.isNotEmpty &&
            !_categories.any((c) => c.id == _selectedCategoryId)) {
          _selectedCategoryId = _categories.first.id;
        }
      });
    }
  }

  Future<void> _loadCategories() async {
    try {
      final getCategories = sl<GetCategories>();
      final list = await getCategories();
      if (mounted) {
        setState(() {
          _categories = list;
          _isLoadingCategories = false;
          if (list.isNotEmpty) {
            final hasMatch =
                list.any((c) => c.id == _selectedCategoryId);
            if (!hasMatch) {
              _selectedCategoryId = list.first.id;
            }
          }
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingCategories = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _quantityController.dispose();
    _unitController.dispose();
    _locationController.dispose();
    _priceController.dispose();
    _paoValueController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({
    required BuildContext context,
    required DateTime? initialDate,
    required ValueChanged<DateTime> onSelected,
  }) async {
    final picked = await PlatformAdaptive.pickDate(
      context: context,
      initialDate: initialDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      onSelected(picked);
    }
  }

  DateTime? _calculatePaoExpiryDate() {
    final paoVal = int.tryParse(_paoValueController.text.trim());
    final service = sl.isRegistered<DateCalculationService>()
        ? sl<DateCalculationService>()
        : const DateCalculationService();
    return service.calculatePaoEndDate(_openedDate, paoVal, _selectedPaoUnit);
  }

  void _submit(BuildContext context) {
    if (!_formKey.currentState!.validate()) return;

    final quantity = double.tryParse(_quantityController.text.trim());
    final price = double.tryParse(_priceController.text.trim());
    final paoValue = int.tryParse(_paoValueController.text.trim());

    context.read<AddProductCubit>().submitProduct(
      name: _nameController.text,
      categoryId: _selectedCategoryId ?? '',
      brand: _brandController.text,
      imagePath: _imagePath,
      quantity: quantity,
      unit: _unitController.text,
      storageLocation: _locationController.text,
      purchasePrice: price,
      purchaseDate: _purchaseDate,
      expiryDate: _expiryDate,
      openedDate: _openedDate,
      paoValue: paoValue,
      paoUnit: paoValue != null ? _selectedPaoUnit : null,
      notes: _notesController.text,
    );
  }

  Widget _buildLabeledField(
    BuildContext context, {
    required String label,
    required Widget child,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: isDark ? AppColors.offWhite : AppColors.darkCharcoal,
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }

  InputDecoration _buildInputDecoration(
    BuildContext context, {
    String? hintText,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;

    return InputDecoration(
      hintText: hintText,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      hintStyle: TextStyle(
        fontSize: 14,
        color: isDark ? AppColors.mutedTextDark : AppColors.mutedTextLight,
      ),
      filled: true,
      fillColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Theme.of(context).colorScheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(
          color: Theme.of(context).colorScheme.error,
          width: 1.5,
        ),
      ),
    );
  }

  Widget _buildDateField({
    required BuildContext context,
    required DateTime? date,
    required String placeholder,
    required IconData icon,
    required VoidCallback onTap,
    required VoidCallback onClear,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: isDark ? AppColors.mutedTextDark : AppColors.mutedTextLight,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                date != null ? _dateFormatter.format(date) : placeholder,
                style: TextStyle(
                  fontSize: 14,
                  color: date != null
                      ? (isDark ? AppColors.offWhite : AppColors.darkCharcoal)
                      : (isDark ? AppColors.mutedTextDark : AppColors.mutedTextLight),
                ),
              ),
            ),
            if (date != null)
              GestureDetector(
                onTap: onClear,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.close,
                    size: 18,
                    color: isDark ? AppColors.mutedTextDark : AppColors.mutedTextLight,
                  ),
                ),
              )
            else
              Icon(
                Icons.chevron_right,
                size: 20,
                color: isDark ? AppColors.mutedTextDark : AppColors.mutedTextLight,
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage() async {
    final imageService = sl<ImageService>();
    final action = await imageService.showImageSourceDialog(
      context,
      hasExistingImage: _imagePath != null && _imagePath!.isNotEmpty,
    );

    if (action == null) return;

    if (action == ImageAction.delete) {
      setState(() => _imagePath = null);
      return;
    }

    final source = action == ImageAction.camera
        ? ImageSource.camera
        : ImageSource.gallery;

    final picked = await imageService.pickImage(source);
    if (picked != null) {
      final savedPath = await imageService.saveProductImage(picked);
      if (mounted) {
        setState(() {
          _imagePath = savedPath;
        });
      }
    }
  }

  Widget _buildImagePickerTile(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isApple = PlatformAdaptive.isIOS(context);
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;

    return _buildLabeledField(
      context,
      label: 'Foto Produk (Opsional)',
      child: InkWell(
        key: const Key('pick_image_button'),
        onTap: _pickImage,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 120,
          width: double.infinity,
          decoration: BoxDecoration(
            color: isDark ? AppColors.subtleDark : AppColors.subtleLight,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: borderColor),
          ),
          child: _imagePath != null && _imagePath!.isNotEmpty
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(9),
                      child: Image.file(
                        File(_imagePath!),
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const Center(
                          child: Icon(Icons.broken_image, size: 36),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: GestureDetector(
                        onTap: () => setState(() => _imagePath = null),
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: const BoxDecoration(
                            color: Color(0xFF1F2937),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isApple ? CupertinoIcons.camera : Icons.camera_alt_outlined,
                      size: 28,
                      color: isDark
                          ? AppColors.mutedTextDark
                          : AppColors.mutedTextLight,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tambah Foto Produk',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: isDark
                            ? AppColors.mutedTextDark
                            : AppColors.mutedTextLight,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isApple = PlatformAdaptive.isIOS(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final paoCalculated = _calculatePaoExpiryDate();

    return BlocProvider(
      create: (_) => sl<AddProductCubit>(),
      child: BlocConsumer<AddProductCubit, AddProductState>(
        listener: (context, state) {
          if (state is AddProductSuccess) {
            if (_appliedShoppingItem != null &&
                sl.isRegistered<RemoveShoppingItem>()) {
              sl<RemoveShoppingItem>()(_appliedShoppingItem!.id);
            }
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Produk "${state.product.name}" berhasil ditambahkan.',
                ),
                backgroundColor: Theme.of(context).colorScheme.primary,
              ),
            );
            context.pop(true);
          } else if (state is AddProductFailure) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
            );
          }
        },
        builder: (context, state) {
          final isSubmitting = state is AddProductLoading;

          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                icon: Icon(isApple ? CupertinoIcons.xmark : Icons.close),
                tooltip: 'Tutup',
                onPressed: () => context.pop(),
              ),
              centerTitle: true,
              title: const Text(
                'Tambah Produk',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              actions: [
                if (sl.isRegistered<TemplateListCubit>())
                  TextButton.icon(
                    key: const Key('add_product_pick_template_button'),
                    onPressed: isSubmitting ? null : _pickTemplate,
                    icon: Icon(
                      isApple
                          ? CupertinoIcons.bookmark
                          : Icons.bookmarks_outlined,
                      size: 16,
                    ),
                    label: const Text(
                      'Template',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
              elevation: 0,
              backgroundColor: isDark ? const Color(0xFF1F242E) : Colors.white,
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(
                  value: 0.65,
                  minHeight: 3,
                  backgroundColor: isDark ? AppColors.subtleDark : AppColors.subtleLight,
                  valueColor: const AlwaysStoppedAnimation(
                    AppColors.primaryBlue,
                  ),
                ),
              ),
            ),
            bottomNavigationBar: Container(
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                MediaQuery.of(context).padding.bottom + 12,
              ),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1F242E) : Colors.white,
                border: Border(
                  top: BorderSide(
                    color: isDark ? AppColors.borderDark : AppColors.borderLight,
                    width: 1,
                  ),
                ),
              ),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: isSubmitting ? null : () => _submit(context),
                  child: isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Simpan Produk',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ),
            body: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  if (_appliedTemplate != null) ...[
                    Container(
                      key: const Key('template_prefill_banner'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF172538)
                            : const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF1D4ED8)
                              : const Color(0xFF93C5FD),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            isApple
                                ? CupertinoIcons.bookmark_fill
                                : Icons.bookmark_added_outlined,
                            size: 18,
                            color: isDark
                                ? AppColors.lightBlue
                                : AppColors.primaryBlue,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Dibuat dari template "${_appliedTemplate!.name}". Silakan isi atau konfirmasi tanggal pembelian, EXP, atau tanggal dibuka.',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                height: 1.4,
                                color: isDark
                                    ? AppColors.offWhite
                                    : AppColors.darkCharcoal,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  if (_appliedShoppingItem != null) ...[
                    Container(
                      key: const Key('shopping_prefill_banner'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF172538)
                            : const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF1D4ED8)
                              : const Color(0xFF93C5FD),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            isApple
                                ? CupertinoIcons.cart_badge_plus
                                : Icons.add_shopping_cart_outlined,
                            size: 18,
                            color: isDark
                                ? AppColors.lightBlue
                                : AppColors.primaryBlue,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Dibuat dari Shopping List "${_appliedShoppingItem!.name}". Silakan isi tanggal pembelian, EXP, atau tanggal dibuka.',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                height: 1.4,
                                color: isDark
                                    ? AppColors.offWhite
                                    : AppColors.darkCharcoal,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // --- Notice Banner (Reference Callout Box) ---
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.subtleDark : AppColors.subtleLight,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isDark ? AppColors.borderDark : AppColors.borderLight,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 20,
                          color: isDark
                              ? AppColors.offWhite
                              : AppColors.darkCharcoal,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Catat produk untuk memantau tanggal EXP dan PAO tepat waktu.',
                            style: TextStyle(
                              fontSize: 13,
                              color: isDark
                                  ? AppColors.offWhite
                                  : AppColors.darkCharcoal,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // --- Section 1: Informasi Produk ---
                  Text(
                    'Informasi Produk',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark
                          ? AppColors.offWhite
                          : AppColors.darkCharcoal,
                    ),
                  ),
                  const SizedBox(height: 16),

                  _buildImagePickerTile(context),
                  const SizedBox(height: 16),

                  _buildLabeledField(
                    context,
                    label: 'Nama Produk *',
                    child: TextFormField(
                      key: const Key('product_name_field'),
                      controller: _nameController,
                      decoration: _buildInputDecoration(
                        context,
                        hintText: 'Misal: Susu UHT, Sunscreen, Sabun Mandi',
                        prefixIcon: Icon(
                          isApple
                              ? CupertinoIcons.bag
                              : Icons.shopping_bag_outlined,
                        ),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Nama produk wajib diisi';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(height: 16),

                  _buildLabeledField(
                    context,
                    label: 'Kategori *',
                    child: _isLoadingCategories
                        ? const LinearProgressIndicator()
                        : DropdownButtonFormField<String>(
                            initialValue: _selectedCategoryId,
                            decoration: _buildInputDecoration(
                              context,
                              hintText: 'Pilih kategori produk',
                              prefixIcon: Icon(
                                isApple
                                    ? CupertinoIcons.tag
                                    : Icons.category_outlined,
                              ),
                            ),
                            items: _categories.map((cat) {
                              return DropdownMenuItem<String>(
                                value: cat.id,
                                child: Text(cat.name),
                              );
                            }).toList(),
                            onChanged: (val) {
                              setState(() {
                                _selectedCategoryId = val;
                              });
                            },
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return 'Pilih kategori produk';
                              }
                              return null;
                            },
                          ),
                  ),
                  const SizedBox(height: 16),

                  _buildLabeledField(
                    context,
                    label: 'Brand / Merek (Opsional)',
                    child: TextFormField(
                      key: const Key('product_brand_field'),
                      controller: _brandController,
                      decoration: _buildInputDecoration(
                        context,
                        hintText: 'Misal: Ultra Milk, Skintific',
                        prefixIcon: Icon(
                          isApple
                              ? CupertinoIcons.bookmark
                              : Icons.branding_watermark_outlined,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 28),

                  // --- Section 2: Tanggal & Siklus Hidup ---
                  Text(
                    'Tanggal & Siklus Hidup',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark
                          ? AppColors.offWhite
                          : AppColors.darkCharcoal,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Catat tanggal EXP dan PAO secara terpisah untuk pemantauan yang tepat.',
                    style: TextStyle(
                      fontSize: 13,
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Tanggal Pembelian
                  _buildLabeledField(
                    context,
                    label: 'Tanggal Pembelian',
                    child: _buildDateField(
                      context: context,
                      date: _purchaseDate,
                      placeholder: 'Belum ditentukan',
                      icon: isApple
                          ? CupertinoIcons.calendar
                          : Icons.calendar_today_outlined,
                      onTap: () => _pickDate(
                        context: context,
                        initialDate: _purchaseDate,
                        onSelected: (d) => setState(() => _purchaseDate = d),
                      ),
                      onClear: () => setState(() => _purchaseDate = null),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Tanggal EXP
                  _buildLabeledField(
                    context,
                    label: 'Tanggal Kedaluwarsa (EXP)',
                    child: _buildDateField(
                      context: context,
                      date: _expiryDate,
                      placeholder: 'Belum ditentukan',
                      icon: isApple
                          ? CupertinoIcons.calendar_badge_minus
                          : Icons.event_busy_outlined,
                      onTap: () => _pickDate(
                        context: context,
                        initialDate: _expiryDate,
                        onSelected: (d) => setState(() => _expiryDate = d),
                      ),
                      onClear: () => setState(() => _expiryDate = null),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Tanggal Kemasan Dibuka
                  _buildLabeledField(
                    context,
                    label: 'Tanggal Kemasan Dibuka',
                    child: _buildDateField(
                      context: context,
                      date: _openedDate,
                      placeholder: 'Belum dibuka (Status: Stored)',
                      icon: isApple
                          ? CupertinoIcons.lock_open
                          : Icons.lock_open_outlined,
                      onTap: () => _pickDate(
                        context: context,
                        initialDate: _openedDate,
                        onSelected: (d) => setState(() => _openedDate = d),
                      ),
                      onClear: () => setState(() => _openedDate = null),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // PAO Header with info dialog trigger
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Period After Opening (PAO)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppColors.mutedTextDark
                              : AppColors.mutedTextLight,
                        ),
                      ),
                      const PaoInfoButton(),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Side-by-side: Durasi PAO & Satuan PAO
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: _buildLabeledField(
                          context,
                          label: 'Durasi PAO',
                          child: TextFormField(
                            key: const Key('product_pao_field'),
                            controller: _paoValueController,
                            keyboardType: TextInputType.number,
                            decoration: _buildInputDecoration(
                              context,
                              hintText: 'Misal: 6 atau 12',
                              prefixIcon: Icon(
                                isApple
                                    ? CupertinoIcons.timer
                                    : Icons.timelapse_outlined,
                              ),
                            ),
                            onChanged: (_) => setState(() {}),
                            validator: (val) {
                              if (val != null && val.trim().isNotEmpty) {
                                final num = int.tryParse(val.trim());
                                if (num == null || num <= 0) {
                                  return 'Harus angka > 0';
                                }
                              }
                              return null;
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 3,
                        child: _buildLabeledField(
                          context,
                          label: 'Satuan PAO',
                          child: DropdownButtonFormField<PaoUnit>(
                            initialValue: _selectedPaoUnit,
                            decoration: _buildInputDecoration(context),
                            items: PaoUnit.values.map((unit) {
                              return DropdownMenuItem<PaoUnit>(
                                value: unit,
                                child: Text(unit.displayName),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _selectedPaoUnit = val;
                                });
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Quick chips: 3M, 6M, 12M, 24M
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Pilihan Cepat:',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.outline,
                        ),
                      ),
                      ...['3', '6', '12', '24'].map((months) {
                        final isSelected =
                            _paoValueController.text == months &&
                            _selectedPaoUnit == PaoUnit.month;
                        return ActionChip(
                          visualDensity: VisualDensity.compact,
                          label: Text('${months}M'),
                          backgroundColor: isSelected
                              ? (isDark ? AppColors.primaryBlue : AppColors.darkCharcoal)
                              : (isDark ? AppColors.subtleDark : AppColors.subtleLight),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                            side: BorderSide(
                              color: isSelected
                                  ? (isDark ? AppColors.primaryBlue : AppColors.darkCharcoal)
                                  : (isDark ? AppColors.borderDark : AppColors.borderLight),
                              width: 1,
                            ),
                          ),
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: isSelected
                                ? Colors.white
                                : (isDark ? AppColors.offWhite : const Color(0xFF374151)),
                          ),
                          onPressed: () {
                            setState(() {
                              _paoValueController.text = months;
                              _selectedPaoUnit = PaoUnit.month;
                            });
                          },
                        );
                      }),
                    ],
                  ),

                  // Dynamic PAO preview
                  if (paoCalculated != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.subtleDark : AppColors.subtleLight,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isDark ? AppColors.borderDark : AppColors.borderLight,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isApple
                                ? CupertinoIcons.info_circle
                                : Icons.info_outline,
                            size: 18,
                            color: AppColors.skincareAndBeauty,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Estimasi PAO berakhir: ${_dateFormatter.format(paoCalculated)}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.skincareAndBeauty,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 28),

                  // --- Section 3: Informasi Tambahan ---
                  Text(
                    'Informasi Tambahan',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark
                          ? AppColors.offWhite
                          : AppColors.darkCharcoal,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Side-by-side: Jumlah & Satuan
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: _buildLabeledField(
                          context,
                          label: 'Jumlah',
                          child: TextFormField(
                            controller: _quantityController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: _buildInputDecoration(
                              context,
                              hintText: '1',
                              prefixIcon: Icon(
                                isApple
                                    ? CupertinoIcons.number
                                    : Icons.numbers_outlined,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 3,
                        child: _buildLabeledField(
                          context,
                          label: 'Satuan',
                          child: TextFormField(
                            controller: _unitController,
                            decoration: _buildInputDecoration(
                              context,
                              hintText: 'pcs, ml, g',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  _buildLabeledField(
                    context,
                    label: 'Lokasi Penyimpanan',
                    child: TextFormField(
                      controller: _locationController,
                      decoration: _buildInputDecoration(
                        context,
                        hintText: 'Misal: Kulkas, Lemari Dapur, Kamar Mandi',
                        prefixIcon: Icon(
                          isApple
                              ? CupertinoIcons.location
                              : Icons.place_outlined,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  _buildLabeledField(
                    context,
                    label: 'Harga Pembelian (Rp)',
                    child: TextFormField(
                      controller: _priceController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: _buildInputDecoration(
                        context,
                        hintText: 'Misal: 45000',
                        prefixIcon: Icon(
                          isApple
                              ? CupertinoIcons.money_dollar
                              : Icons.attach_money_outlined,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  _buildLabeledField(
                    context,
                    label: 'Catatan Tambahan',
                    child: TextFormField(
                      controller: _notesController,
                      maxLines: 3,
                      decoration: _buildInputDecoration(
                        context,
                        hintText:
                            'Instruksi penyimpanan atau catatan pribadi...',
                        prefixIcon: Icon(
                          isApple
                              ? CupertinoIcons.doc_text
                              : Icons.notes_outlined,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
