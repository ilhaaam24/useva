import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:useva/core/services/notification_service.dart';

void main() {
  test('configureLocalTimeZone sets tz.local from IANA timezone identifier',
      () async {
    final service = FlutterNotificationService(
      timezoneNameProvider: () async => 'Asia/Jakarta',
    );

    final location = await service.configureLocalTimeZone();
    expect(location.name, equals('Asia/Jakarta'));
    expect(tz.local.name, equals('Asia/Jakarta'));
    expect(
      location.currentTimeZone.offset,
      equals(const Duration(hours: 7)),
    );
  });

  test('configureLocalTimeZone falls back to matching system UTC offset on channel error',
      () async {
    final service = FlutterNotificationService(
      timezoneNameProvider: () async => throw Exception('No platform channel'),
    );

    final location = await service.configureLocalTimeZone();
    expect(
      location.currentTimeZone.offset,
      equals(DateTime.now().timeZoneOffset),
    );
  });
}
