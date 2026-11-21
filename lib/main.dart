import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'core/di/injection_container.dart' as di;
import 'core/router/app_router.dart';
import 'core/services/notification_service.dart';
import 'core/theme/app_theme.dart';
import 'features/settings/domain/repositories/settings_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await di.init();

  // Initialize local notifications & wire tap navigation (Tasks 7.1 & 7.11)
  // Permissions are requested contextually when scheduling the first reminder
  // or enabling notifications in Settings (Useva_design.md §9.1).
  final notificationService = di.sl<NotificationService>();
  await notificationService.initialize(
    onNotificationTap: AppRouter.handleNotificationPayload,
  );

  // Check persisted onboarding state (Sprint 9 Tasks 9.1 & 9.2)
  bool showOnboarding = false;
  try {
    final settings = await di.sl<SettingsRepository>().getSettings();
    showOnboarding = !settings.hasSeenOnboarding;
  } catch (_) {}

  runApp(UsevaApp(showOnboarding: showOnboarding));
}

class UsevaApp extends StatefulWidget {
  final bool showOnboarding;

  const UsevaApp({super.key, this.showOnboarding = false});

  @override
  State<UsevaApp> createState() => _UsevaAppState();
}

class _UsevaAppState extends State<UsevaApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = AppRouter.createRouter(showOnboarding: widget.showOnboarding);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Useva',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      routerConfig: _router,
    );
  }
}
