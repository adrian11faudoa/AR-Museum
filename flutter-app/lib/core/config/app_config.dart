import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

class AppConfig {
  static const List<Locale> supportedLocales = [
    Locale('en'), Locale('es'), Locale('fr'), Locale('de'),
    Locale('zh'), Locale('ja'), Locale('ar'), Locale('pt'),
    Locale('it'), Locale('ko'),
  ];

  static const List<LocalizationsDelegate> localizationsDelegates = [
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  static const String appName          = 'AR Museum';
  static const int    recognitionFpsMs = 800;
  static const double highConfidence   = 0.85;
  static const double lowConfidence    = 0.70;
  static const int    cacheMaxMB       = 500;
}
