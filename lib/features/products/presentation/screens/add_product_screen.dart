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
import '../../../../core/widgets/ios_surface.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../categories/domain/usecases/get_categories.dart';
import '../../../shopping_list/domain/entities/shopping_list_item.dart';
import '../../../shopping_list/domain/usecases/remove_shopping_item.dart';
import '../../../templates/domain/entities/product_template.dart';
import '../../../templates/presentation/bloc/template_list_cubit.dart';
import '../../../templates/presentation/widgets/template_list_sheet.dart';
import '../../domain/entities/product.dart';
import '../../domain/services/barcode_lookup_service.dart';
import '../../domain/services/date_calculation_service.dart';
import '../../domain/usecases/decrease_product_quantity.dart';
import '../bloc/add_product_cubit.dart';
import '../bloc/add_product_state.dart';
import '../widgets/expiry_ocr_sheet.dart';
import '../widgets/pao_info_button.dart';
import 'barcode_scanner_screen.dart';

class AddProductScreen extends StatefulWidget {
  final ProductTemplate? initialTemplate;
  final ShoppingListItem? initialShoppingItem;
  final Product? initialDuplicateProduct;
  final Future<String?> Function(BuildContext context)? onScanBarcode;
  final Future<DateTime?> Function(BuildContext context)? onScanExpiryDate;

  const AddProductScreen({
    super.key,
    this.initialTemplate,
    this.initialShoppingItem,
    this.initialDuplicateProduct,
    this.onScanBarcode,
    this.onScanExpiryDate,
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
  Product? _appliedDuplicate;

  List<Category> _categories = [];
  bool _isLoadingCategories = true;
  bool _isLookingUpBarcode = false;

  final _dateFormatter = DateFormat('dd MMM yyyy');

  @override
  void initState() {
    super.initState();
    if (widget.initialTemplate != null) {
      _applyTemplateFields(widget.initialTemplate!);
    } else if (widget.initialShoppingItem != null) {
      _applyShoppingItemFields(widget.initialShoppingItem!);
    } else if (widget.initialDuplicateProduct != null) {
      _applyDuplicateProductFields(widget.initialDuplicateProduct!);
    }
    _loadCategories();
  }

  void _applyDuplicateProductFields(Product product) {
    _appliedDuplicate = product;
    _appliedTemplate = null;
    _appliedShoppingItem = null;
    _nameController.text = product.name;
    _brandController.text = product.brand ?? '';
    _selectedCategoryId = product.categoryId;
    _imagePath = product.imagePath;
    if (product.quantity != null) {
      _quantityController.text =
          DecreaseProductQuantity.formatQuantity(product.quantity!);
    }
    _unitController.text = product.unit ?? '';
    _locationController.text = product.storageLocation ?? '';
    if (product.purchasePrice != null) {
      _priceController.text =
          DecreaseProductQuantity.formatQuantity(product.purchasePrice!);
    }
    _paoValueController.text = product.paoValue?.toString() ?? '';
    _selectedPaoUnit = product.paoUnit ?? PaoUnit.month;
    _notesController.text = product.notes ?? '';
    // Keep dates fresh for the new batch
    _purchaseDate = null;
    _expiryDate = null;
    _openedDate = null;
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

  Future<void> _scanBarcodeAndLookup() async {
    if (_isLookingUpBarcode) return;

    final String? barcode;
    if (widget.onScanBarcode != null) {
      barcode = await widget.onScanBarcode!(context);
    } else {
      barcode = await Navigator.of(context).push<String>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => const BarcodeScannerScreen(),
        ),
      );
    }

    if (barcode == null || barcode.trim().isEmpty || !mounted) return;

    setState(() => _isLookingUpBarcode = true);
    try {
      final lookupService = sl.isRegistered<BarcodeLookupService>()
          ? sl<BarcodeLookupService>()
          : BarcodeLookupService();
      final info = await lookupService.lookupBarcode(barcode.trim());
      if (!mounted) return;

      if (info != null && info.hasProductDetails) {
        setState(() {
          if (info.name != null && info.name!.isNotEmpty) {
            _nameController.text = info.name!;
          }
          if (info.brand != null && info.brand!.isNotEmpty) {
            _brandController.text = info.brand!;
          }
          if (info.suggestedCategoryId != null &&
              _categories.any((c) => c.id == info.suggestedCategoryId)) {
            _selectedCategoryId = info.suggestedCategoryId;
          }
          if (info.quantity != null && _quantityController.text.trim().isEmpty) {
            _quantityController.text =
                DecreaseProductQuantity.formatQuantity(info.quantity!);
          }
          if (info.unit != null &&
              info.unit!.isNotEmpty &&
              _unitController.text.trim().isEmpty) {
            _unitController.text = info.unit!;
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Product found from ${info.source}.'),
          ),
        );
      } else {
        if (_notesController.text.trim().isEmpty) {
          _notesController.text = 'Barcode: ${barcode.trim()}';
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Barcode ${barcode.trim()} is not in the database yet. Please enter the product name manually.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLookingUpBarcode = false);
      }
    }
  }

  Future<void> _scanExpiryDateWithOcr() async {
    final DateTime? scannedDate;
    if (widget.onScanExpiryDate != null) {
      scannedDate = await widget.onScanExpiryDate!(context);
    } else {
      scannedDate = await showExpiryOcrSheet(context: context);
    }

    if (scannedDate != null && mounted) {
      setState(() => _expiryDate = scannedDate);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'EXP date set to ${_dateFormatter.format(scannedDate)}.',
          ),
        ),
      );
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
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isDark ? AppColors.mutedTextDark : AppColors.mutedTextLight,
            ),
          ),
        ),
        const SizedBox(height: 7),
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

    return InputDecoration(
      hintText: hintText,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      hintStyle: TextStyle(
        fontSize: 14.5,
        color: isDark ? AppColors.mutedTextDark : const Color(0xFF9CA3AF),
      ),
      filled: true,
      fillColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: isDark ? AppColors.lightBlue : AppColors.primaryBlue,
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Theme.of(context).colorScheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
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

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(16),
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
    final hasImage = _imagePath != null && _imagePath!.isNotEmpty;
    final mutedColor =
        isDark ? AppColors.mutedTextDark : AppColors.mutedTextLight;

    return _buildLabeledField(
      context,
      label: 'Product Photo',
      child: InkWell(
        key: const Key('pick_image_button'),
        onTap: _pickImage,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 64,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              if (hasImage)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(
                    File(_imagePath!),
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 48,
                      height: 48,
                      color: isDark
                          ? AppColors.subtleDark
                          : AppColors.subtleLight,
                      child: Icon(
                        Icons.broken_image_outlined,
                        size: 20,
                        color: mutedColor,
                      ),
                    ),
                  ),
                )
              else
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.subtleDark
                        : AppColors.subtleLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isApple ? CupertinoIcons.camera : Icons.camera_alt_outlined,
                    size: 20,
                    color: mutedColor,
                  ),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  hasImage ? 'Change Photo' : 'Add Product Photo',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: hasImage
                        ? (isDark ? AppColors.offWhite : AppColors.darkCharcoal)
                        : mutedColor,
                  ),
                ),
              ),
              if (hasImage)
                GestureDetector(
                  onTap: () => setState(() => _imagePath = null),
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(Icons.close, size: 18, color: mutedColor),
                  ),
                )
              else
                Icon(Icons.chevron_right, size: 20, color: mutedColor),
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
                  'Product "${state.product.name}" added.',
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
              leading: Padding(
                padding: const EdgeInsets.only(left: 12),
                child: IosHeaderAction(
                  icon: isApple ? CupertinoIcons.xmark : Icons.close,
                  tooltip: 'Close',
                  onPressed: () => context.pop(),
                ),
              ),
              centerTitle: true,
              title: const Text(
                'Add Product',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                  letterSpacing: -0.2,
                ),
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
              scrolledUnderElevation: 0,
              backgroundColor: isDark ? AppColors.darkCharcoal : AppColors.offWhite,
            ),
            bottomNavigationBar: Container(
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                MediaQuery.of(context).padding.bottom + 14,
              ),
              color: isDark ? AppColors.darkCharcoal : AppColors.offWhite,
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: isDark
                              ? AppColors.surfaceDark
                              : AppColors.surfaceLight,
                          foregroundColor: isDark
                              ? AppColors.offWhite
                              : AppColors.inkLight,
                          elevation: 0,
                          shape: const StadiumBorder(),
                        ),
                        onPressed: isSubmitting ? null : () => context.pop(),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 52,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primaryBlue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: const StadiumBorder(),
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
                                'Save Product',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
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
                            ? const Color(0xFF1D304D)
                            : const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(14),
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
                              'Created from template "${_appliedTemplate!.name}". Please enter or confirm the purchase, EXP, or opened date.',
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
                            ? const Color(0xFF1D304D)
                            : const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(14),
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
                              'Created from Shopping List "${_appliedShoppingItem!.name}". Please enter the purchase, EXP, or opened date.',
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

                  if (_appliedDuplicate != null) ...[
                    Container(
                      key: const Key('duplicate_prefill_banner'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF1D304D)
                            : const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isApple
                                ? CupertinoIcons.doc_on_doc
                                : Icons.copy_all_outlined,
                            size: 18,
                            color: isDark
                                ? AppColors.lightBlue
                                : AppColors.primaryBlue,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'New batch from "${_appliedDuplicate!.name}". Set a new EXP date.',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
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

                  // --- Quick Scan Actions (Barcode & EXP OCR) ---
                  Row(
                    children: [
                      Expanded(
                        child: Material(
                          color: isDark
                              ? AppColors.surfaceDark
                              : AppColors.surfaceLight,
                          shape: const StadiumBorder(),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            key: const Key('add_product_scan_barcode_button'),
                            onTap: (isSubmitting || _isLookingUpBarcode)
                                ? null
                                : _scanBarcodeAndLookup,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (_isLookingUpBarcode)
                                    const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  else
                                    Icon(
                                      isApple
                                          ? CupertinoIcons.barcode_viewfinder
                                          : Icons.qr_code_scanner_rounded,
                                      size: 18,
                                      color: isDark
                                          ? AppColors.lightBlue
                                          : AppColors.primaryBlue,
                                    ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      _isLookingUpBarcode
                                          ? 'Looking up...'
                                          : 'Scan Barcode',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: isDark
                                            ? AppColors.offWhite
                                            : AppColors.inkLight,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Material(
                          color: isDark
                              ? AppColors.surfaceDark
                              : AppColors.surfaceLight,
                          shape: const StadiumBorder(),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            key: const Key('add_product_scan_exp_button'),
                            onTap: isSubmitting ? null : _scanExpiryDateWithOcr,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    isApple
                                        ? CupertinoIcons.doc_text_viewfinder
                                        : Icons.document_scanner_outlined,
                                    size: 18,
                                    color: AppColors.skincareAndBeauty,
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      'Scan EXP',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: isDark
                                            ? AppColors.offWhite
                                            : AppColors.inkLight,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // --- Section 1: Informasi Produk ---
                  Text(
                    'Product Information',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? AppColors.offWhite
                          : AppColors.darkCharcoal,
                    ),
                  ),
                  const SizedBox(height: 12),

                  _buildImagePickerTile(context),
                  const SizedBox(height: 12),

                  _buildLabeledField(
                    context,
                    label: 'Product Name *',
                    child: TextFormField(
                      key: const Key('product_name_field'),
                      controller: _nameController,
                      decoration: _buildInputDecoration(
                        context,
                        hintText: 'e.g. UHT Milk, Sunscreen, Body Wash',
                        prefixIcon: Icon(
                          isApple
                              ? CupertinoIcons.bag
                              : Icons.shopping_bag_outlined,
                        ),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Product name is required';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(height: 12),

                  _buildLabeledField(
                    context,
                    label: 'Category *',
                    child: _isLoadingCategories
                        ? const LinearProgressIndicator()
                        : DropdownButtonFormField<String>(
                            initialValue: _selectedCategoryId,
                            decoration: _buildInputDecoration(
                              context,
                              hintText: 'Select a category',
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
                                return 'Please select a category';
                              }
                              return null;
                            },
                          ),
                  ),
                  const SizedBox(height: 12),

                  _buildLabeledField(
                    context,
                    label: 'Brand',
                    child: TextFormField(
                      key: const Key('product_brand_field'),
                      controller: _brandController,
                      decoration: _buildInputDecoration(
                        context,
                        hintText: 'e.g. Ultra Milk, Skintific',
                        prefixIcon: Icon(
                          isApple
                              ? CupertinoIcons.bookmark
                              : Icons.branding_watermark_outlined,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // --- Section 2: Tanggal & Siklus Hidup ---
                  Text(
                    'Dates & Lifecycle',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? AppColors.offWhite
                          : AppColors.darkCharcoal,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Tanggal Pembelian
                  _buildLabeledField(
                    context,
                    label: 'Purchase Date',
                    child: _buildDateField(
                      context: context,
                      date: _purchaseDate,
                      placeholder: 'Not set',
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
                  const SizedBox(height: 12),

                  // Tanggal EXP with quick OCR shortcut
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Text(
                              'Expiry Date (EXP)',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? AppColors.mutedTextDark
                                    : AppColors.mutedTextLight,
                              ),
                            ),
                          ),
                          GestureDetector(
                            key: const Key('exp_field_scan_shortcut'),
                            onTap: isSubmitting ? null : _scanExpiryDateWithOcr,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isApple
                                      ? CupertinoIcons.camera_viewfinder
                                      : Icons.document_scanner_outlined,
                                  size: 15,
                                  color: isDark
                                      ? AppColors.lightBlue
                                      : AppColors.primaryBlue,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Scan',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: isDark
                                        ? AppColors.lightBlue
                                        : AppColors.primaryBlue,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      _buildDateField(
                        context: context,
                        date: _expiryDate,
                        placeholder: 'Not set',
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
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Tanggal Kemasan Dibuka
                  _buildLabeledField(
                    context,
                    label: 'Date Opened',
                    child: _buildDateField(
                      context: context,
                      date: _openedDate,
                      placeholder: 'Not opened yet (Status: Stored)',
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
                  const SizedBox(height: 12),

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
                          label: 'PAO Duration',
                          child: TextFormField(
                            key: const Key('product_pao_field'),
                            controller: _paoValueController,
                            keyboardType: TextInputType.number,
                            decoration: _buildInputDecoration(
                              context,
                              hintText: 'e.g. 6 or 12',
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
                                  return 'Must be > 0';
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
                          label: 'PAO Unit',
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
                        'Quick Select:',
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
                              ? (isDark ? AppColors.lightBlue : AppColors.primaryBlue)
                              : (isDark ? AppColors.surfaceDark : AppColors.surfaceLight),
                          side: BorderSide.none,
                          shape: const StadiumBorder(),
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelected
                                ? Colors.white
                                : (isDark ? AppColors.offWhite : AppColors.inkLight),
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
                        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                        borderRadius: BorderRadius.circular(12),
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
                              'Estimated PAO end: ${_dateFormatter.format(paoCalculated)}',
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

                  const SizedBox(height: 20),

                  // --- Section 3: Informasi Tambahan ---
                  Text(
                    'Additional Details',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? AppColors.offWhite
                          : AppColors.darkCharcoal,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Side-by-side: Jumlah & Satuan
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: _buildLabeledField(
                          context,
                          label: 'Quantity',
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
                          label: 'Unit',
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
                  const SizedBox(height: 12),

                  _buildLabeledField(
                    context,
                    label: 'Storage Location',
                    child: TextFormField(
                      controller: _locationController,
                      decoration: _buildInputDecoration(
                        context,
                        hintText: 'e.g. Fridge, Pantry, Bathroom',
                        prefixIcon: Icon(
                          isApple
                              ? CupertinoIcons.location
                              : Icons.place_outlined,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  _buildLabeledField(
                    context,
                    label: 'Purchase Price (Rp)',
                    child: TextFormField(
                      controller: _priceController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: _buildInputDecoration(
                        context,
                        hintText: 'e.g. 45000',
                        prefixIcon: Icon(
                          isApple
                              ? CupertinoIcons.money_dollar
                              : Icons.attach_money_outlined,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  _buildLabeledField(
                    context,
                    label: 'Additional Notes',
                    child: TextFormField(
                      controller: _notesController,
                      maxLines: 3,
                      decoration: _buildInputDecoration(
                        context,
                        hintText:
                            'Storage instructions or personal notes...',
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
