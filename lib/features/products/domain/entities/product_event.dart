import 'package:equatable/equatable.dart';
import '../../../../core/constants/enums.dart';

class ProductEvent extends Equatable {
  final String id;
  final String productId;
  final EventType eventType;
  final DateTime eventDate;
  final String? note;

  const ProductEvent({
    required this.id,
    required this.productId,
    required this.eventType,
    required this.eventDate,
    this.note,
  });

  @override
  List<Object?> get props => [id, productId, eventType, eventDate, note];
}

