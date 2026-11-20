import 'package:equatable/equatable.dart';
import '../../../../core/constants/enums.dart';

class ProductTemplate extends Equatable {
  final String id;
  final String name;
  final String? brand;
  final String categoryId;
  final String? imagePath;
  final String? unit;
  final String? storageLocation;
  final int? paoValue;
  final PaoUnit? paoUnit;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ProductTemplate({
    required this.id,
    required this.name,
    this.brand,
    required this.categoryId,
    this.imagePath,
    this.unit,
    this.storageLocation,
    this.paoValue,
    this.paoUnit,
    required this.createdAt,
    required this.updatedAt,
  });

  ProductTemplate copyWith({
    String? id,
    String? name,
    String? brand,
    String? categoryId,
    String? imagePath,
    String? unit,
    String? storageLocation,
    int? paoValue,
    PaoUnit? paoUnit,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ProductTemplate(
      id: id ?? this.id,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      categoryId: categoryId ?? this.categoryId,
      imagePath: imagePath ?? this.imagePath,
      unit: unit ?? this.unit,
      storageLocation: storageLocation ?? this.storageLocation,
      paoValue: paoValue ?? this.paoValue,
      paoUnit: paoUnit ?? this.paoUnit,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        brand,
        categoryId,
        imagePath,
        unit,
        storageLocation,
        paoValue,
        paoUnit,
        createdAt,
        updatedAt,
      ];
}

