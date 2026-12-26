import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

abstract class NotificationService {
  bool get isInitialized;
  bool get hasPermission;

  Future<bool> initialize({
    void Function(String? payload)? onNotificationTap,
  });

  Future<bool> requestPermissions();

  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? payload,
  });

  Future<void> showInstantNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  });

  Future<void> cancelNotification(int id);

  Future<void> cancelAllForProduct(List<int> notificationIds);

  Future<void> cancelAll();
}

class FlutterNotificationService implements NotificationService {
  static const String _channelId = 'useva_reminders';
  static const String _channelName = 'Useva Product Reminders';
  static const String _channelDescription =
      'Reminders for product expiration dates (EXP) and Period After Opening (PAO).';

  final FlutterLocalNotificationsPlugin _plugin;
  final Future<String> Function()? timezoneNameProvider;
  bool _isInitialized = false;
  bool _hasPermission = false;

  FlutterNotificationService({
    FlutterLocalNotificationsPlugin? plugin,
    this.timezoneNameProvider,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  @override
  bool get isInitialized => _isInitialized;

  @override
  bool get hasPermission => _hasPermission;

  /// Initializes timezone database and sets [tz.local] to the device's local IANA
  /// timezone so scheduled reminders fire at the user's actual local wall-clock time.
  @visibleForTesting
  Future<tz.Location> configureLocalTimeZone() async {
    try {
      tz_data.initializeTimeZones();
    } catch (_) {}

    try {
      final tzName = timezoneNameProvider != null
          ? await timezoneNameProvider!()
          : (await FlutterTimezone.getLocalTimezone()).identifier;
      if (tzName.trim().isNotEmpty) {
        final location = tz.getLocation(tzName.trim());
        tz.setLocalLocation(location);
        return location;
      }
    } catch (_) {
      // Fall back to matching the system's current UTC offset
    }

    final currentOffset = DateTime.now().timeZoneOffset;
    for (final location in tz.timeZoneDatabase.locations.values) {
      if (location.currentTimeZone.offset == currentOffset) {
        tz.setLocalLocation(location);
        return location;
      }
    }

    tz.setLocalLocation(tz.UTC);
    return tz.UTC;
  }

  @override
  Future<bool> initialize({
    void Function(String? payload)? onNotificationTap,
  }) async {
    if (_isInitialized) return true;

    await configureLocalTimeZone();

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    try {
      final result = await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          onNotificationTap?.call(response.payload);
        },
      );
      _isInitialized = result ?? true;

      // Check if app was cold-launched by tapping a notification
      final launchDetails = await _plugin.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true) {
        final payload = launchDetails?.notificationResponse?.payload;
        if (payload != null && payload.isNotEmpty) {
          onNotificationTap?.call(payload);
        }
      }
      return _isInitialized;
    } catch (_) {
      _isInitialized = false;
      return false;
    }
  }

  @override
  Future<bool> requestPermissions() async {
    try {
      if (kIsWeb) {
        _hasPermission = false;
        return false;
      }

      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidImpl = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        final granted = await androidImpl?.requestNotificationsPermission();
        _hasPermission = granted ?? true;
        return _hasPermission;
      }

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosImpl = _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        final granted = await iosImpl?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        _hasPermission = granted ?? false;
        return _hasPermission;
      }

      if (defaultTargetPlatform == TargetPlatform.macOS) {
        final macImpl = _plugin.resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin>();
        final granted = await macImpl?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        _hasPermission = granted ?? false;
        return _hasPermission;
      }

      _hasPermission = true;
      return true;
    } catch (_) {
      _hasPermission = false;
      return false;
    }
  }

  @override
  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? payload,
  }) async {
    if (!_isInitialized) {
      await initialize();
    }

    final tzScheduledDate = tz.TZDateTime.from(scheduledDate, tz.local);

    const notificationDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
      macOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzScheduledDate,
        notificationDetails: notificationDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: payload,
      );
    } catch (_) {
      // Safely ignore platform channel errors in headless/test environments
    }
  }

  @override
  Future<void> showInstantNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!_isInitialized) {
      await initialize();
    }

    const notificationDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
      macOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: notificationDetails,
        payload: payload,
      );
    } catch (_) {
      // Safely ignore platform channel errors in headless/test environments
    }
  }

  @override
  Future<void> cancelNotification(int id) async {
    try {
      await _plugin.cancel(id: id);
    } catch (_) {}
  }

  @override
  Future<void> cancelAllForProduct(List<int> notificationIds) async {
    for (final id in notificationIds) {
      await cancelNotification(id);
    }
  }

  @override
  Future<void> cancelAll() async {
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }
}

