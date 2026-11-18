import 'package:equatable/equatable.dart';
import '../../domain/entities/product.dart';

abstract class AddProductState extends Equatable {
  const AddProductState();

  @override
  List<Object?> get props => [];
}

class AddProductInitial extends AddProductState {
  const AddProductInitial();
}

class AddProductLoading extends AddProductState {
  const AddProductLoading();
}

class AddProductSuccess extends AddProductState {
  final Product product;

  const AddProductSuccess(this.product);

  @override
  List<Object?> get props => [product];
}

class AddProductFailure extends AddProductState {
  final String message;

  const AddProductFailure(this.message);

  @override
  List<Object?> get props => [message];
}

