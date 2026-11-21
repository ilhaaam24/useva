import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import 'core/di/injection_container.dart' as di;
import 'core/router/app_router.dart';
import 'core/services/notification_service.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/app_date_formatter.dart';
import 'features/settings/domain/repositories/settings_repository.dart';
import 'features/settings/presentation/bloc/theme_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppDateFormatter.initialize();
  await di.init();

  // Initialize local notifications & wire tap navigation (Tasks 7.1 & 7.11)
  // Permissions are requested contextually when scheduling the first reminder
  // or enabling notifications in Settings (Useva_design.md §9.1).
  final notificationService = di.sl<NotificationService>();
  await notificationService.initialize(
    onNotificationTap: AppRouter.handleNotificationPayload,
  );

  // Load persisted onboarding & theme settings
  bool showOnboarding = false;
  try {
    final settingsRepo = di.sl<SettingsRepository>();
    final settings = await settingsRepo.getSettings();
    showOnboarding = !settings.hasSeenOnboarding;
    di.sl<ThemeCubit>().setAppThemeMode(settings.themeMode);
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
  late final ThemeCubit _themeCubit;
  bool _ownsThemeCubit = false;

  @override
  void initState() {
    super.initState();
    _router = AppRouter.createRouter(showOnboarding: widget.showOnboarding);
    if (di.sl.isRegistered<ThemeCubit>()) {
      _themeCubit = di.sl<ThemeCubit>();
    } else {
      _themeCubit = ThemeCubit();
      _ownsThemeCubit = true;
    }
  }

  @override
  void dispose() {
    if (_ownsThemeCubit) {
      _themeCubit.close();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeMode>(
      bloc: _themeCubit,
      builder: (context, themeMode) {
        return MaterialApp.router(
          title: 'Useva',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          supportedLocales: const [
            Locale('id', 'ID'),
            Locale('en', 'US'),
          ],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          routerConfig: _router,
        );
      },
    );
  }
}
