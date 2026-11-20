import 'package:equatable/equatable.dart';
import '../../../../core/constants/enums.dart';
import '../../../products/domain/entities/product.dart';

class CalendarProductEvent extends Equatable {
  final Product product;
  final ReminderDateType dateType;
  final DateTime eventDate;
  final ProductDateStatus status;
  final String statusLabel;

  const CalendarProductEvent({
    required this.product,
    required this.dateType,
    required this.eventDate,
    required this.status,
    required this.statusLabel,
  });

  bool get isExpiry => dateType == ReminderDateType.expiry;
  bool get isPao => dateType == ReminderDateType.pao;

  @override
  List<Object?> get props => [
        product,
        dateType,
        eventDate,
        status,
        statusLabel,
      ];
}

