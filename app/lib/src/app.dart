import 'dart:async';
import 'dart:ui';

import 'package:animal_island_ui_flutter/animal_island_ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/app_environment.dart';
import 'core/app_localizations.dart';
import 'core/app_router.dart';
import 'core/app_state.dart';
import 'core/services.dart';

Future<void> bootstrapLifeMap() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('FlutterError: ${details.exceptionAsString()}');
    debugPrintStack(stackTrace: details.stack);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('PlatformDispatcher error: $error');
    debugPrintStack(stackTrace: stack);
    return true;
  };
  appPrefs = await initCorePreferences();
  await initCoreServices();
  runZonedGuarded(
    () => runApp(const ProviderScope(child: LifeMapApp())),
    (error, stack) {
      debugPrint('runZonedGuarded error: $error');
      debugPrintStack(stackTrace: stack);
    },
  );
}

class LifeMapApp extends ConsumerWidget {
  const LifeMapApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(
      appStateProvider.select((state) => state.settings),
    );
    final router = ref.watch(goRouterProvider);

    return MaterialApp.router(
      title: 'LifeMap',
      debugShowCheckedModeBanner: false,
      theme: buildAnimalIslandTheme(
        mode: settings.themeMode == AppThemeMode.night
            ? AnimalIslandThemeMode.night
            : AnimalIslandThemeMode.day,
      ),
      locale: settings.locale.toLocale(),
      supportedLocales: SupportedLocale.values
          .map((item) => item.toLocale())
          .toList(),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
    );
  }
}
