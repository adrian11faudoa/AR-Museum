import 'package:amplify_auth_cognito/amplify_auth_cognito.dart';
import 'package:amplify_flutter/amplify_flutter.dart';
import 'package:amplify_storage_s3/amplify_storage_s3.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core/config/app_config.dart';
import 'core/config/amplify_config.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/storage/hive_adapters.dart';
import 'shared/providers/accessibility_provider.dart';
import 'shared/providers/locale_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor:            Colors.transparent,
      statusBarIconBrightness:   Brightness.light,
    ),
  );

  await Hive.initFlutter();
  registerHiveAdapters();
  await Future.wait([
    Hive.openBox<String>('exhibits_cache'),
    Hive.openBox<String>('offline_content'),
    Hive.openBox<String>('user_prefs'),
    Hive.openBox<String>('bookmarks'),
    Hive.openBox<String>('visit_history'),
  ]);

  await _configureAmplify();

  runApp(const ProviderScope(child: ARMuseumApp()));
}

Future<void> _configureAmplify() async {
  if (Amplify.isConfigured) return;
  try {
    await Amplify.addPlugins([AmplifyAuthCognito(), AmplifyStorageS3()]);
    await Amplify.configure(amplifyConfig);
  } on AmplifyAlreadyConfiguredException {
    safePrint('Amplify already configured.');
  } catch (e) {
    safePrint('Error configuring Amplify: $e');
  }
}

class ARMuseumApp extends ConsumerWidget {
  const ARMuseumApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router        = ref.watch(appRouterProvider);
    final accessibility = ref.watch(accessibilityProvider);
    final locale        = ref.watch(localeProvider);

    return MaterialApp.router(
      title:               AppConfig.appName,
      debugShowCheckedModeBanner: false,
      routerConfig:        router,
      theme:               AppTheme.light(accessibility),
      darkTheme:           AppTheme.dark(accessibility),
      themeMode:           accessibility.useHighContrast ? ThemeMode.dark : ThemeMode.system,
      locale:              locale,
      supportedLocales:    AppConfig.supportedLocales,
      localizationsDelegates: AppConfig.localizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(accessibility.textScaleFactor),
        ),
        child: child!,
      ),
    );
  }
}
