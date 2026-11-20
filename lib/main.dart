import 'package:flutter/material.dart';

import 'core/di/injection_container.dart' as di;
import 'core/router/app_router.dart';
import 'core/services/notification_service.dart';
import 'core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await di.init();

  // Initialize local notifications & wire tap navigation (Tasks 7.1 & 7.11)
  final notificationService = di.sl<NotificationService>();
  await notificationService.initialize(
    onNotificationTap: AppRouter.handleNotificationPayload,
  );
  await notificationService.requestPermissions();

  runApp(const UsevaApp());
}

class UsevaApp extends StatelessWidget {
  const UsevaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Useva',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      routerConfig: AppRouter.router,
    );
  }
}
