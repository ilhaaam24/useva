import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/services/notification_service.dart';
import '../../../products/domain/entities/product.dart';
import '../../../products/domain/repositories/product_repository.dart';
import '../../../products/domain/services/date_calculation_service.dart';
import '../../../settings/domain/entities/app_settings.dart';
import '../../../settings/domain/repositories/settings_repository.dart';
import '../entities/reminder_setting.dart';
import '../repositories/reminder_repository.dart';

class ReminderScheduleResult extends Equatable {
  final int scheduledCount;
  final bool permissionDenied;
  final bool notificationsDisabled;

  const ReminderScheduleResult({
    this.scheduledCount = 0,
    this.permissionDenied = false,
    this.notificationsDisabled = false,
  });

  @override
  List<Object?> get props => [
        scheduledCount,
        permissionDenied,
        notificationsDisabled,
      ];
}

class ReminderService {
  final NotificationService notificationService;
  final ReminderRepository reminderRepository;
  final SettingsRepository settingsRepository;
  final ProductRepository? productRepository;
  final DateCalculationService dateCalculationService;
  final Uuid uuid;

  ReminderService({
    required this.notificationService,
    required this.reminderRepository,
    required this.settingsRepository,
    this.productRepository,
    this.dateCalculationService = const DateCalculationService(),
    Uuid? uuid,
  }) : uuid = uuid ?? const Uuid();

  /// Generates a stable positive 32-bit integer notification ID for a given
  /// (productId, dateType, daysBefore) combination.
  static int generateNotificationId(
    String productId,
    ReminderDateType dateType,
    int daysBefore,
  ) {
    final key = '$productId:${dateType.name}:$daysBefore';
    int hash = 2166136261;
    for (final unit in key.codeUnits) {
      hash ^= unit;
      hash = (hash * 16777619) & 0x7FFFFFFF;
    }
    return hash == 0 ? 1 : hash;
  }

  /// Builds notification title and body including:
  /// product name, date type (EXP/PAO), and days remaining (Task 7.10).
  static ({String title, String body}) buildNotificationContent({
    required String productName,
    required ReminderDateType dateType,
    required int daysBefore,
  }) {
    final typeLabel = dateType.displayName; // 'EXP' or 'PAO'
    final title = '$typeLabel Reminder: $productName';

    final String body;
    if (daysBefore == 0) {
      body = dateType == ReminderDateType.expiry
          ? '$productName reaches its EXP date today.'
          : '$productName PAO period ends today.';
    } else {
      final dayWord = daysBefore == 1 ? 'day' : 'days';
      body = dateType == ReminderDateType.expiry
          ? '$productName reaches its EXP date in $daysBefore $dayWord.'
          : '$productName PAO period ends in $daysBefore $dayWord.';
    }

    return (title: title, body: body);
  }

  /// Schedules local notifications for [product] based on EXP and PAO end date
  /// separately using offsets H-7, H-3, H-1, H-0 (Tasks 7.3, 7.4, 7.5).
  Future<ReminderScheduleResult> scheduleRemindersForProduct(
    Product product, {
    DateTime? now,
    bool requestPermissionIfNeeded = true,
  }) async {
    if (!product.isActive) {
      return const ReminderScheduleResult(scheduledCount: 0);
    }

    final settings = await settingsRepository.getSettings();
    if (!settings.notificationsEnabled) {
      return const ReminderScheduleResult(
        scheduledCount: 0,
        notificationsDisabled: true,
      );
    }

    bool granted = notificationService.hasPermission;
    if (!granted && requestPermissionIfNeeded) {
      granted = await notificationService.requestPermissions();
    }
    if (!granted) {
      return const ReminderScheduleResult(
        scheduledCount: 0,
        permissionDenied: true,
      );
    }

    final currentNow = now ?? DateTime.now();
    final (hour, minute) = settings.parsedPreferredTime;
    final offsets = settings.reminderOffsets.isEmpty
        ? AppSettings.defaultOffsets
        : settings.reminderOffsets;

    final scheduledRecords = <ReminderSetting>[];

    // 1. Schedule EXP reminders separately if enabled and expiryDate exists
    if (settings.expRemindersEnabled && product.expiryDate != null) {
      await _scheduleForDate(
        product: product,
        targetDate: product.expiryDate!,
        dateType: ReminderDateType.expiry,
        offsets: offsets,
        hour: hour,
        minute: minute,
        now: currentNow,
        outRecords: scheduledRecords,
      );
    }

    // 2. Schedule PAO reminders separately if enabled and openedDate + PAO exist
    final paoEndDate =
        dateCalculationService.calculatePaoEndDateForProduct(product);
    if (settings.paoRemindersEnabled && paoEndDate != null) {
      await _scheduleForDate(
        product: product,
        targetDate: paoEndDate,
        dateType: ReminderDateType.pao,
        offsets: offsets,
        hour: hour,
        minute: minute,
        now: currentNow,
        outRecords: scheduledRecords,
      );
    }

    // 3. Persist ReminderSetting records in database (Task 7.5)
    await reminderRepository.saveRemindersForProduct(
      product.id,
      scheduledRecords,
    );

    return ReminderScheduleResult(scheduledCount: scheduledRecords.length);
  }

  /// Cancels existing reminders for [product] and schedules updated ones (Task 7.3 & 7.7).
  Future<ReminderScheduleResult> rescheduleRemindersForProduct(
    Product product, {
    DateTime? now,
    bool requestPermissionIfNeeded = true,
  }) async {
    await cancelRemindersForProduct(product.id);
    if (!product.isActive) {
      return const ReminderScheduleResult(scheduledCount: 0);
    }
    return scheduleRemindersForProduct(
      product,
      now: now,
      requestPermissionIfNeeded: requestPermissionIfNeeded,
    );
  }

  /// Cancels all scheduled notifications and removes DB records for [productId] (Task 7.3 & 7.8).
  Future<void> cancelRemindersForProduct(String productId) async {
    final existing = await reminderRepository.getRemindersForProduct(productId);
    if (existing.isNotEmpty) {
      final ids = existing.map((r) => r.notificationId).toList();
      await notificationService.cancelAllForProduct(ids);
      await reminderRepository.deleteRemindersForProduct(productId);
    }
  }

  /// Cancels every reminder across all products (used when notifications disabled in Settings).
  Future<void> cancelAllReminders() async {
    await notificationService.cancelAll();
    await reminderRepository.deleteAllReminders();
  }

  /// Reschedules reminders for all currently active products (used when re-enabled in Settings).
  Future<ReminderScheduleResult> rescheduleAllActiveProducts({
    DateTime? now,
  }) async {
    final repo = productRepository;
    if (repo == null) {
      return const ReminderScheduleResult(scheduledCount: 0);
    }

    final activeProducts = await repo.getActiveProducts();
    int totalScheduled = 0;
    for (final product in activeProducts) {
      final result = await rescheduleRemindersForProduct(
        product,
        now: now,
        requestPermissionIfNeeded: false,
      );
      if (result.permissionDenied) {
        return const ReminderScheduleResult(permissionDenied: true);
      }
      if (result.notificationsDisabled) {
        return const ReminderScheduleResult(notificationsDisabled: true);
      }
      totalScheduled += result.scheduledCount;
    }
    return ReminderScheduleResult(scheduledCount: totalScheduled);
  }

  Future<void> _scheduleForDate({
    required Product product,
    required DateTime targetDate,
    required ReminderDateType dateType,
    required List<int> offsets,
    required int hour,
    required int minute,
    required DateTime now,
    required List<ReminderSetting> outRecords,
  }) async {
    final baseTarget = DateTime(
      targetDate.year,
      targetDate.month,
      targetDate.day,
      hour,
      minute,
    );

    for (final daysBefore in offsets) {
      if (daysBefore < 0) continue;

      final scheduledDate = DateTime(
        baseTarget.year,
        baseTarget.month,
        baseTarget.day - daysBefore,
        hour,
        minute,
      );

      // Skip reminders whose trigger time has already passed
      if (!scheduledDate.isAfter(now)) continue;

      final notificationId = generateNotificationId(
        product.id,
        dateType,
        daysBefore,
      );
      final content = buildNotificationContent(
        productName: product.name,
        dateType: dateType,
        daysBefore: daysBefore,
      );

      await notificationService.scheduleNotification(
        id: notificationId,
        title: content.title,
        body: content.body,
        scheduledDate: scheduledDate,
        payload: product.id,
      );

      outRecords.add(
        ReminderSetting(
          id: uuid.v4(),
          productId: product.id,
          dateType: dateType,
          daysBefore: daysBefore,
          isEnabled: true,
          notificationId: notificationId,
        ),
      );
    }
  }
}

