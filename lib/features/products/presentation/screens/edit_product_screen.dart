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
import '../../domain/entities/product.dart';
import '../../domain/services/date_calculation_service.dart';
import '../bloc/edit_product_cubit.dart';
import '../bloc/edit_product_state.dart';
import '../widgets/pao_info_button.dart';

class EditProductScreen extends StatelessWidget {
  final String productId;

  const EditProductScreen({super.key, required this.productId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<EditProductCubit>()..loadProduct(productId),
      child: const _EditProductView(),
    );
  }
}

class _EditProductView extends StatefulWidget {
  const _EditProductView();

  @override
  State<_EditProductView> createState() => _EditProductViewState();
}

class _EditProductViewState extends State<_EditProductView> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _brandController;
  late TextEditingController _quantityController;
  late TextEditingController _unitController;
  late TextEditingController _locationController;
  late TextEditingController _priceController;
  late TextEditingController _paoValueController;
  late TextEditingController _notesController;

  String? _selectedCategoryId;
  PaoUnit _selectedPaoUnit = PaoUnit.month;

  DateTime? _purchaseDate;
  DateTime? _expiryDate;
  DateTime? _openedDate;
  String? _imagePath;

  bool _isInitialized = false;
  final _dateFormatter = DateFormat('dd MMM yyyy');

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _brandController = TextEditingController();
    _quantityController = TextEditingController();
    _unitController = TextEditingController();
    _locationController = TextEditingController();
    _priceController = TextEditingController();
    _paoValueController = TextEditingController();
    _notesController = TextEditingController();
  }

  void _initFromProduct(Product product, List<Category> categories) {
    if (_isInitialized) return;
    _isInitialized = true;

    _nameController.text = product.name;
    _selectedCategoryId = product.categoryId;
    _brandController.text = product.brand ?? '';
    _imagePath = product.imagePath;

    _purchaseDate = product.purchaseDate;
    _expiryDate = product.expiryDate;
    _openedDate = product.openedDate;

    _paoValueController.text = product.paoValue?.toString() ?? '';
    _selectedPaoUnit = product.paoUnit ?? PaoUnit.month;

    if (product.quantity != null) {
      _quantityController.text = product.quantity! % 1 == 0
          ? product.quantity!.toInt().toString()
          : product.quantity!.toString();
    }
    _unitController.text = product.unit ?? '';
    _locationController.text = product.storageLocation ?? '';

    if (product.purchasePrice != null) {
      _priceController.text = product.purchasePrice! % 1 == 0
          ? product.purchasePrice!.toInt().toString()
          : product.purchasePrice!.toString();
    }
    _notesController.text = product.notes ?? '';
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

  void _submit(BuildContext context, Product originalProduct) {
    if (!_formKey.currentState!.validate()) return;

    final quantity = double.tryParse(_quantityController.text.trim());
    final price = double.tryParse(_priceController.text.trim());
    final paoValue = int.tryParse(_paoValueController.text.trim());

    context.read<EditProductCubit>().submitUpdate(
      originalProduct: originalProduct,
      name: _nameController.text,
      categoryId: _selectedCategoryId ?? '',
      brand: _brandController.text,
      imagePath: _imagePath,
      clearImagePath: _imagePath == null && originalProduct.imagePath != null,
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
              color: isDark
                  ? AppColors.mutedTextDark
                  : AppColors.mutedTextLight,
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
              color: isDark
                  ? AppColors.mutedTextDark
                  : AppColors.mutedTextLight,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                date != null ? _dateFormatter.format(date) : placeholder,
                style: TextStyle(
                  fontSize: 14,
                  color: date != null
                      ? (isDark ? AppColors.offWhite : AppColors.darkCharcoal)
                      : (isDark
                            ? AppColors.mutedTextDark
                            : AppColors.mutedTextLight),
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
                    color: isDark
                        ? AppColors.mutedTextDark
                        : AppColors.mutedTextLight,
                  ),
                ),
              )
            else
              Icon(
                Icons.chevron_right,
                size: 20,
                color: isDark
                    ? AppColors.mutedTextDark
                    : AppColors.mutedTextLight,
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
    final mutedColor = isDark
        ? AppColors.mutedTextDark
        : AppColors.mutedTextLight;

    return _buildLabeledField(
      context,
      label: 'Product Photo',
      child: InkWell(
        key: const Key('edit_pick_image_button'),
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

    return BlocConsumer<EditProductCubit, EditProductState>(
      listener: (context, state) {
        if (state is EditProductSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Changes to "${state.product.name}" saved.'),
              backgroundColor: Theme.of(context).colorScheme.primary,
            ),
          );
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop(true);
          } else {
            try {
              context.pop(true);
            } catch (_) {}
          }
        } else if (state is EditProductFailure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
      },
      builder: (context, state) {
        if (state is EditProductLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator.adaptive()),
          );
        }

        if (state is EditProductFailure && state.product == null) {
          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                icon: Icon(isApple ? CupertinoIcons.back : Icons.arrow_back),
                onPressed: () => context.pop(),
              ),
              title: const Text('Edit Product'),
            ),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  state.message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
              ),
            ),
          );
        }

        final product = state is EditProductLoaded
            ? state.product
            : (state is EditProductSubmitting
                  ? state.product
                  : (state is EditProductFailure ? state.product : null));

        final categories = state is EditProductLoaded
            ? state.categories
            : (state is EditProductSubmitting
                  ? state.categories
                  : (state is EditProductFailure
                        ? (state.categories ?? <Category>[])
                        : <Category>[]));

        if (product != null) {
          _initFromProduct(product, categories);
        }

        final isSubmitting = state is EditProductSubmitting;
        final paoCalculated = _calculatePaoExpiryDate();

        return Scaffold(
          appBar: AppBar(
            leading: Padding(
              padding: const EdgeInsets.only(left: 12),
              child: IosHeaderAction(
                icon: isApple ? CupertinoIcons.xmark : Icons.close,
                tooltip: 'Cancel',
                onPressed: () {
                  if (Navigator.of(context).canPop()) {
                    Navigator.of(context).pop();
                  } else {
                    try {
                      context.pop();
                    } catch (_) {}
                  }
                },
              ),
            ),
            centerTitle: true,
            title: const Text(
              'Edit Product',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 17,
                letterSpacing: -0.2,
              ),
            ),
            elevation: 0,
            scrolledUnderElevation: 0,
            backgroundColor: isDark
                ? AppColors.darkCharcoal
                : AppColors.offWhite,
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
                      onPressed: isSubmitting
                          ? null
                          : () {
                              if (context.canPop()) context.pop();
                            },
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
                      onPressed: (isSubmitting || product == null)
                          ? null
                          : () => _submit(context, product),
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
                              'Save Changes',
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
                // --- Section 1: Informasi Produk ---
                Text(
                  'Product Information',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppColors.offWhite : AppColors.darkCharcoal,
                  ),
                ),
                const SizedBox(height: 12),

                _buildImagePickerTile(context),
                const SizedBox(height: 12),

                _buildLabeledField(
                  context,
                  label: 'Product Name *',
                  child: TextFormField(
                    key: const Key('edit_product_name_field'),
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
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedCategoryId,
                    decoration: _buildInputDecoration(
                      context,
                      hintText: 'Select a category',
                      prefixIcon: Icon(
                        isApple ? CupertinoIcons.tag : Icons.category_outlined,
                      ),
                    ),
                    items: categories.map((cat) {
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
                    key: const Key('edit_product_brand_field'),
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
                    color: isDark ? AppColors.offWhite : AppColors.darkCharcoal,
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

                // Tanggal EXP
                _buildLabeledField(
                  context,
                  label: 'Expiry Date (EXP)',
                  child: _buildDateField(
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
                          key: const Key('edit_product_pao_field'),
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
                            ? (isDark
                                  ? AppColors.lightBlue
                                  : AppColors.primaryBlue)
                            : (isDark
                                  ? AppColors.surfaceDark
                                  : AppColors.surfaceLight),
                        side: BorderSide.none,
                        shape: const StadiumBorder(),
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: isSelected
                              ? Colors.white
                              : (isDark
                                    ? AppColors.offWhite
                                    : AppColors.inkLight),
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
                      color: isDark
                          ? AppColors.surfaceDark
                          : AppColors.surfaceLight,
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
                    color: isDark ? AppColors.offWhite : AppColors.darkCharcoal,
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
                      hintText: 'Storage instructions or personal notes...',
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
    );
  }
}
