import 'package:equatable/equatable.dart';
import '../../../../core/constants/enums.dart';

class Product extends Equatable {
  final String id;
  final String name;
  final String? brand;
  final String categoryId;
  final String? imagePath;
  final double? quantity;
  final String? unit;
  final String? storageLocation;
  final DateTime? purchaseDate;
  final DateTime? expiryDate;
  final DateTime? openedDate;
  final int? paoValue;
  final PaoUnit? paoUnit;
  final String? notes;
  final LifecycleStatus lifecycleStatus;
  final double? purchasePrice;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? consumedAt;
  final DateTime? discardedAt;
  final DiscardReason? discardReason;

  const Product({
    required this.id,
    required this.name,
    this.brand,
    required this.categoryId,
    this.imagePath,
    this.quantity,
    this.unit,
    this.storageLocation,
    this.purchaseDate,
    this.expiryDate,
    this.openedDate,
    this.paoValue,
    this.paoUnit,
    this.notes,
    this.lifecycleStatus = LifecycleStatus.stored,
    this.purchasePrice,
    required this.createdAt,
    required this.updatedAt,
    this.consumedAt,
    this.discardedAt,
    this.discardReason,
  });

  bool get isStored => lifecycleStatus == LifecycleStatus.stored;
  bool get isInUse => lifecycleStatus == LifecycleStatus.inUse;
  bool get isConsumed => lifecycleStatus == LifecycleStatus.consumed;
  bool get isDiscarded => lifecycleStatus == LifecycleStatus.discarded;
  bool get isActive => lifecycleStatus.isActive;

  Product copyWith({
    String? id,
    String? name,
    String? brand,
    String? categoryId,
    String? imagePath,
    bool clearImagePath = false,
    double? quantity,
    String? unit,
    String? storageLocation,
    DateTime? purchaseDate,
    DateTime? expiryDate,
    DateTime? openedDate,
    int? paoValue,
    PaoUnit? paoUnit,
    String? notes,
    LifecycleStatus? lifecycleStatus,
    double? purchasePrice,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? consumedAt,
    DateTime? discardedAt,
    DiscardReason? discardReason,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      categoryId: categoryId ?? this.categoryId,
      imagePath: clearImagePath ? null : (imagePath ?? this.imagePath),
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      storageLocation: storageLocation ?? this.storageLocation,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      expiryDate: expiryDate ?? this.expiryDate,
      openedDate: openedDate ?? this.openedDate,
      paoValue: paoValue ?? this.paoValue,
      paoUnit: paoUnit ?? this.paoUnit,
      notes: notes ?? this.notes,
      lifecycleStatus: lifecycleStatus ?? this.lifecycleStatus,
      purchasePrice: purchasePrice ?? this.purchasePrice,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      consumedAt: consumedAt ?? this.consumedAt,
      discardedAt: discardedAt ?? this.discardedAt,
      discardReason: discardReason ?? this.discardReason,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        brand,
        categoryId,
        imagePath,
        quantity,
        unit,
        storageLocation,
        purchaseDate,
        expiryDate,
        openedDate,
        paoValue,
        paoUnit,
        notes,
        lifecycleStatus,
        purchasePrice,
        createdAt,
        updatedAt,
        consumedAt,
        discardedAt,
        discardReason,
      ];
}

