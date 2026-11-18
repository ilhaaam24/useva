import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/platform_adaptive.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../categories/domain/usecases/get_categories.dart';
import '../bloc/add_product_cubit.dart';
import '../bloc/add_product_state.dart';

class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key});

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

  List<Category> _categories = [];
  bool _isLoadingCategories = true;
  bool _isAdditionalExpanded = false;

  final _dateFormatter = DateFormat('dd MMM yyyy');

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final getCategories = sl<GetCategories>();
      final list = await getCategories();
      if (mounted) {
        setState(() {
          _categories = list;
          _isLoadingCategories = false;
          if (list.isNotEmpty && _selectedCategoryId == null) {
            _selectedCategoryId = list.first.id;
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
    if (_openedDate == null) return null;
    final paoVal = int.tryParse(_paoValueController.text.trim());
    if (paoVal == null || paoVal <= 0) return null;

    switch (_selectedPaoUnit) {
      case PaoUnit.month:
        final newMonth = _openedDate!.month + paoVal;
        return DateTime(_openedDate!.year, newMonth, _openedDate!.day);
      case PaoUnit.year:
        return DateTime(_openedDate!.year + paoVal, _openedDate!.month, _openedDate!.day);
    }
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

  @override
  Widget build(BuildContext context) {
    final isApple = PlatformAdaptive.isIOS(context);
    final paoCalculated = _calculatePaoExpiryDate();

    return BlocProvider(
      create: (_) => sl<AddProductCubit>(),
      child: BlocConsumer<AddProductCubit, AddProductState>(
        listener: (context, state) {
          if (state is AddProductSuccess) {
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
              centerTitle: isApple,
              title: const Text('Tambah Produk'),
              actions: [
                if (isSubmitting)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Center(
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator.adaptive(
                          strokeWidth: 2,
                        ),
                      ),
                    ),
                  )
                else if (isApple)
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    onPressed: () => _submit(context),
                    child: const Text(
                      'Simpan',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  )
                else
                  TextButton.icon(
                    onPressed: () => _submit(context),
                    icon: const Icon(Icons.check),
                    label: const Text('Simpan'),
                  ),
              ],
            ),
            body: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // --- Section 1: Informasi Utama ---
                  Text(
                    'Informasi Utama',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: 'Nama Produk *',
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
                  const SizedBox(height: 12),
                  if (_isLoadingCategories)
                    const LinearProgressIndicator()
                  else
                    DropdownButtonFormField<String>(
                      initialValue: _selectedCategoryId,
                      decoration: InputDecoration(
                        labelText: 'Kategori *',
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
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _brandController,
                    decoration: InputDecoration(
                      labelText: 'Brand / Merek (Opsional)',
                      hintText: 'Misal: Ultra Milk, Skintific',
                      prefixIcon: Icon(
                        isApple
                            ? CupertinoIcons.bookmark
                            : Icons.branding_watermark_outlined,
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),
                  // --- Section 2: Tanggal & Siklus Hidup ---
                  Text(
                    'Tanggal & Siklus Hidup (EXP & PAO)',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Catat tanggal EXP dan PAO secara terpisah untuk pemantauan yang tepat.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Tanggal Pembelian
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.outlineVariant
                            .withValues(alpha: 0.5),
                      ),
                    ),
                    leading: Icon(
                      isApple
                          ? CupertinoIcons.calendar
                          : Icons.calendar_today_outlined,
                    ),
                    title: const Text('Tanggal Pembelian'),
                    subtitle: Text(
                      _purchaseDate != null
                          ? _dateFormatter.format(_purchaseDate!)
                          : 'Belum ditentukan',
                    ),
                    trailing: _purchaseDate != null
                        ? IconButton(
                            icon: Icon(
                              isApple
                                  ? CupertinoIcons.clear_circled
                                  : Icons.clear,
                            ),
                            onPressed: () =>
                                setState(() => _purchaseDate = null),
                          )
                        : Icon(
                            isApple
                                ? CupertinoIcons.chevron_right
                                : Icons.chevron_right,
                          ),
                    onTap: () => _pickDate(
                      context: context,
                      initialDate: _purchaseDate,
                      onSelected: (d) => setState(() => _purchaseDate = d),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Tanggal EXP
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.outlineVariant
                            .withValues(alpha: 0.5),
                      ),
                    ),
                    leading: Icon(
                      isApple
                          ? CupertinoIcons.calendar_badge_minus
                          : Icons.event_busy_outlined,
                    ),
                    title: const Text('Tanggal Kedaluwarsa (EXP)'),
                    subtitle: Text(
                      _expiryDate != null
                          ? _dateFormatter.format(_expiryDate!)
                          : 'Belum ditentukan',
                    ),
                    trailing: _expiryDate != null
                        ? IconButton(
                            icon: Icon(
                              isApple
                                  ? CupertinoIcons.clear_circled
                                  : Icons.clear,
                            ),
                            onPressed: () => setState(() => _expiryDate = null),
                          )
                        : Icon(
                            isApple
                                ? CupertinoIcons.chevron_right
                                : Icons.chevron_right,
                          ),
                    onTap: () => _pickDate(
                      context: context,
                      initialDate: _expiryDate,
                      onSelected: (d) => setState(() => _expiryDate = d),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Tanggal Dibuka
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.outlineVariant
                            .withValues(alpha: 0.5),
                      ),
                    ),
                    leading: Icon(
                      isApple
                          ? CupertinoIcons.lock_open
                          : Icons.lock_open_outlined,
                    ),
                    title: const Text('Tanggal Kemasan Dibuka'),
                    subtitle: Text(
                      _openedDate != null
                          ? _dateFormatter.format(_openedDate!)
                          : 'Belum dibuka (Status: Stored)',
                    ),
                    trailing: _openedDate != null
                        ? IconButton(
                            icon: Icon(
                              isApple
                                  ? CupertinoIcons.clear_circled
                                  : Icons.clear,
                            ),
                            onPressed: () => setState(() => _openedDate = null),
                          )
                        : Icon(
                            isApple
                                ? CupertinoIcons.chevron_right
                                : Icons.chevron_right,
                          ),
                    onTap: () => _pickDate(
                      context: context,
                      initialDate: _openedDate,
                      onSelected: (d) => setState(() => _openedDate = d),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // PAO (Period After Opening)
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: _paoValueController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Durasi PAO',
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
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<PaoUnit>(
                          initialValue: _selectedPaoUnit,
                          decoration: const InputDecoration(
                            labelText: 'Satuan PAO',
                          ),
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
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Quick Duration Selector Chips (3M, 6M, 12M, 24M)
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
                              ? AppColors.primaryBlue.withValues(alpha: 0.15)
                              : null,
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: isSelected
                                ? AppColors.primaryBlue
                                : Theme.of(context).colorScheme.onSurface,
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

                  // Dynamic PAO preview if opened date and PAO duration are available
                  if (paoCalculated != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.skincareAndBeauty
                            .withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isApple
                                ? CupertinoIcons.info_circle
                                : Icons.info_outline,
                            size: 16,
                            color: AppColors.skincareAndBeauty,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Estimasi PAO berakhir: ${_dateFormatter.format(paoCalculated)}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.skincareAndBeauty,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // --- Section 3: Informasi Tambahan (Progressive Disclosure) ---
                  Theme(
                    data: Theme.of(context).copyWith(
                      dividerColor: Colors.transparent,
                    ),
                    child: ExpansionTile(
                      initiallyExpanded: _isAdditionalExpanded,
                      onExpansionChanged: (val) {
                        setState(() => _isAdditionalExpanded = val);
                      },
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: const EdgeInsets.only(top: 8),
                      title: Text(
                        'Informasi Tambahan (Opsional)',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        'Kuantitas, lokasi penyimpanan, harga, dan catatan',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.outline,
                        ),
                      ),
                      children: [
                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: TextFormField(
                                controller: _quantityController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                decoration: InputDecoration(
                                  labelText: 'Jumlah',
                                  hintText: '1',
                                  prefixIcon: Icon(
                                    isApple
                                        ? CupertinoIcons.number
                                        : Icons.numbers_outlined,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: TextFormField(
                                controller: _unitController,
                                decoration: const InputDecoration(
                                  labelText: 'Satuan',
                                  hintText: 'pcs, ml, g, pack',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _locationController,
                          decoration: InputDecoration(
                            labelText: 'Lokasi Penyimpanan',
                            hintText: 'Misal: Kulkas, Lemari Dapur, Kamar Mandi',
                            prefixIcon: Icon(
                              isApple
                                  ? CupertinoIcons.location
                                  : Icons.place_outlined,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _priceController,
                          keyboardType:
                              const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Harga Pembelian (Rp)',
                            hintText: 'Misal: 45000',
                            prefixIcon: Icon(
                              isApple
                                  ? CupertinoIcons.money_dollar
                                  : Icons.attach_money_outlined,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _notesController,
                          maxLines: 3,
                          decoration: InputDecoration(
                            labelText: 'Catatan Tambahan',
                            hintText:
                                'Instruksi penyimpanan atau catatan pribadi...',
                            prefixIcon: Icon(
                              isApple
                                  ? CupertinoIcons.doc_text
                                  : Icons.notes_outlined,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Submit Button
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(isApple ? 10 : 12),
                      ),
                    ),
                    onPressed: isSubmitting ? null : () => _submit(context),
                    icon: isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator.adaptive(
                              strokeWidth: 2,
                            ),
                          )
                        : Icon(
                            isApple
                                ? CupertinoIcons.check_mark_circled
                                : Icons.save_outlined,
                          ),
                    label: Text(
                      isSubmitting ? 'Menyimpan...' : 'Simpan Produk',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
