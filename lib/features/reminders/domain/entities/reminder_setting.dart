import 'package:equatable/equatable.dart';
import '../../../../core/constants/enums.dart';

class ReminderSetting extends Equatable {
  final String id;
  final String productId;
  final ReminderDateType dateType;
  final int daysBefore;
  final bool isEnabled;
  final int notificationId;

  const ReminderSetting({
    required this.id,
    required this.productId,
    required this.dateType,
    required this.daysBefore,
    this.isEnabled = true,
    required this.notificationId,
  });

  @override
  List<Object?> get props => [
        id,
        productId,
        dateType,
        daysBefore,
        isEnabled,
        notificationId,
      ];
}

