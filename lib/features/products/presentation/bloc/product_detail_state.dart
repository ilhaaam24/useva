import 'package:equatable/equatable.dart';
import '../../../categories/domain/entities/category.dart';
import '../../domain/entities/product.dart';

abstract class ProductDetailState extends Equatable {
  const ProductDetailState();

  @override
  List<Object?> get props => [];
}

class ProductDetailLoading extends ProductDetailState {
  const ProductDetailLoading();
}

class ProductDetailLoaded extends ProductDetailState {
  final Product product;
  final Category? category;

  const ProductDetailLoaded({
    required this.product,
    this.category,
  });

  @override
  List<Object?> get props => [product, category];
}

class ProductDetailNotFound extends ProductDetailState {
  const ProductDetailNotFound();
}

class ProductDetailError extends ProductDetailState {
  final String message;

  const ProductDetailError(this.message);

  @override
  List<Object?> get props => [message];
}

class ProductDetailDeleted extends ProductDetailState {
  final String productName;

  const ProductDetailDeleted(this.productName);

  @override
  List<Object?> get props => [productName];
}
