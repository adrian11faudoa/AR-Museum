import 'dart:ui';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

class LocaleNotifier extends Notifier<Locale> {
  @override
  Locale build() {
    final saved = Hive.box<String>('user_prefs').get('locale');
    if (saved != null) {
      final parts = saved.split('_');
      return parts.length == 2 ? Locale(parts[0], parts[1]) : Locale(parts[0]);
    }
    return const Locale('en');
  }

  void setLocale(Locale locale) {
    state = locale;
    Hive.box<String>('user_prefs').put('locale', locale.toString());
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(LocaleNotifier.new);
