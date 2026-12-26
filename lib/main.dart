import 'dart:ui';

import 'package:flutter/foundation.dart';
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

void _configureGlobalErrorHandling() {
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('FlutterError: ${details.exceptionAsString()}');
  };

  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    debugPrint('Uncaught async error: $error\n$stack');
    return true;
  };

  if (kReleaseMode) {
    ErrorWidget.builder = (FlutterErrorDetails details) {
      return const Material(
        color: Colors.white,
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Something went wrong. Please reload the screen.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Color(0xFF111318)),
            ),
          ),
        ),
      );
    };
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _configureGlobalErrorHandling();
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

  @override
  void initState() {
    super.initState();
    _router = AppRouter.createRouter(showOnboarding: widget.showOnboarding);
    if (!di.sl.isRegistered<ThemeCubit>()) {
      di.sl.registerLazySingleton<ThemeCubit>(() => ThemeCubit());
    }
    _themeCubit = di.sl<ThemeCubit>();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ThemeCubit>.value(
      value: _themeCubit,
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        bloc: _themeCubit,
        builder: (context, themeMode) {
          return MaterialApp.router(
            title: 'Useva',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeMode,
            locale: const Locale('en', 'US'),
            supportedLocales: const [
              Locale('en', 'US'),
              Locale('id', 'ID'),
            ],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            routerConfig: _router,
          );
        },
      ),
    );
  }
}
