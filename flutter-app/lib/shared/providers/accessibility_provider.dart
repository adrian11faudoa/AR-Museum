import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

enum AccessibilityMode { none, deuteranopia, protanopia, tritanopia }

class AccessibilitySettings {
  final double textScaleFactor;
  final AccessibilityMode colorblindMode;
  final bool useHighContrast;
  final bool largeTargets;
  final bool reduceMotion;
  final bool audioDescriptions;

  const AccessibilitySettings({
    this.textScaleFactor   = 1.0,
    this.colorblindMode    = AccessibilityMode.none,
    this.useHighContrast   = false,
    this.largeTargets      = false,
    this.reduceMotion      = false,
    this.audioDescriptions = false,
  });

  AccessibilitySettings copyWith({
    double? textScaleFactor, AccessibilityMode? colorblindMode,
    bool? useHighContrast, bool? largeTargets, bool? reduceMotion, bool? audioDescriptions,
  }) => AccessibilitySettings(
    textScaleFactor:   textScaleFactor   ?? this.textScaleFactor,
    colorblindMode:    colorblindMode    ?? this.colorblindMode,
    useHighContrast:   useHighContrast   ?? this.useHighContrast,
    largeTargets:      largeTargets      ?? this.largeTargets,
    reduceMotion:      reduceMotion      ?? this.reduceMotion,
    audioDescriptions: audioDescriptions ?? this.audioDescriptions,
  );

  Map<String, dynamic> toJson() => {
    'textScaleFactor':   textScaleFactor,
    'colorblindMode':    colorblindMode.name,
    'useHighContrast':   useHighContrast,
    'largeTargets':      largeTargets,
    'reduceMotion':      reduceMotion,
    'audioDescriptions': audioDescriptions,
  };

  factory AccessibilitySettings.fromJson(Map<String, dynamic> j) => AccessibilitySettings(
    textScaleFactor:   (j['textScaleFactor'] as num?)?.toDouble() ?? 1.0,
    colorblindMode:    AccessibilityMode.values.firstWhere(
      (m) => m.name == j['colorblindMode'], orElse: () => AccessibilityMode.none),
    useHighContrast:   j['useHighContrast']   as bool? ?? false,
    largeTargets:      j['largeTargets']      as bool? ?? false,
    reduceMotion:      j['reduceMotion']      as bool? ?? false,
    audioDescriptions: j['audioDescriptions'] as bool? ?? false,
  );
}

class AccessibilityNotifier extends Notifier<AccessibilitySettings> {
  static const _key = 'a11y_prefs';

  @override
  AccessibilitySettings build() {
    final raw = Hive.box<String>('user_prefs').get(_key);
    if (raw == null) return const AccessibilitySettings();
    try { return AccessibilitySettings.fromJson(jsonDecode(raw) as Map<String, dynamic>); }
    catch (_) { return const AccessibilitySettings(); }
  }

  void setTextScale(double v)           => _update(state.copyWith(textScaleFactor:   v));
  void setColorblindMode(AccessibilityMode m) => _update(state.copyWith(colorblindMode: m));
  void setHighContrast(bool v)          => _update(state.copyWith(useHighContrast:   v));
  void setLargeTargets(bool v)          => _update(state.copyWith(largeTargets:      v));
  void setReduceMotion(bool v)          => _update(state.copyWith(reduceMotion:      v));
  void setAudioDescriptions(bool v)     => _update(state.copyWith(audioDescriptions: v));

  void _update(AccessibilitySettings s) {
    state = s;
    Hive.box<String>('user_prefs').put(_key, jsonEncode(s.toJson()));
  }
}

final accessibilityProvider =
    NotifierProvider<AccessibilityNotifier, AccessibilitySettings>(AccessibilityNotifier.new);
