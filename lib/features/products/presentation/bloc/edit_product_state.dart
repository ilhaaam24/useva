import 'package:equatable/equatable.dart';
import '../../../categories/domain/entities/category.dart';
import '../../domain/entities/product.dart';

abstract class EditProductState extends Equatable {
  const EditProductState();

  @override
  List<Object?> get props => [];
}

class EditProductInitial extends EditProductState {
  const EditProductInitial();
}

class EditProductLoading extends EditProductState {
  const EditProductLoading();
}

class EditProductLoaded extends EditProductState {
  final Product product;
  final List<Category> categories;

  const EditProductLoaded({
    required this.product,
    required this.categories,
  });

  @override
  List<Object?> get props => [product, categories];
}

class EditProductSubmitting extends EditProductState {
  final Product product;
  final List<Category> categories;

  const EditProductSubmitting({
    required this.product,
    required this.categories,
  });

  @override
  List<Object?> get props => [product, categories];
}

class EditProductSuccess extends EditProductState {
  final Product product;

  const EditProductSuccess(this.product);

  @override
  List<Object?> get props => [product];
}

class EditProductFailure extends EditProductState {
  final String message;
  final Product? product;
  final List<Category>? categories;

  const EditProductFailure(
    this.message, {
    this.product,
    this.categories,
  });

  @override
  List<Object?> get props => [message, product, categories];
}

