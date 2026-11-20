import 'package:equatable/equatable.dart';

class ShoppingListItem extends Equatable {
  final String id;
  final String name;
  final String? brand;
  final String categoryId;
  final double? quantity;
  final String? unit;
  final bool isChecked;
  final String? sourceProductId;
  final DateTime createdAt;

  const ShoppingListItem({
    required this.id,
    required this.name,
    this.brand,
    required this.categoryId,
    this.quantity,
    this.unit,
    this.isChecked = false,
    this.sourceProductId,
    required this.createdAt,
  });

  ShoppingListItem copyWith({
    String? id,
    String? name,
    String? brand,
    String? categoryId,
    double? quantity,
    String? unit,
    bool? isChecked,
    String? sourceProductId,
    DateTime? createdAt,
  }) {
    return ShoppingListItem(
      id: id ?? this.id,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      categoryId: categoryId ?? this.categoryId,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      isChecked: isChecked ?? this.isChecked,
      sourceProductId: sourceProductId ?? this.sourceProductId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        brand,
        categoryId,
        quantity,
        unit,
        isChecked,
        sourceProductId,
        createdAt,
      ];
}

