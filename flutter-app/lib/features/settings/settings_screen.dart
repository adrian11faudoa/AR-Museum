import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/providers/accessibility_provider.dart';

String _labelForMode(AccessibilityMode mode) {
  switch (mode) {
    case AccessibilityMode.none:         return 'None (default)';
    case AccessibilityMode.deuteranopia: return 'Deuteranopia (red-green)';
    case AccessibilityMode.protanopia:   return 'Protanopia (red-blind)';
    case AccessibilityMode.tritanopia:   return 'Tritanopia (blue-yellow)';
  }
}

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a11y  = ref.watch(accessibilityProvider);
    final notif = ref.read(accessibilityProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          _SectionTitle('Accessibility'),
          ListTile(
            title: const Text('Text Size'),
            subtitle: Slider(
              value:      a11y.textScaleFactor,
              min: 0.8,   max: 1.6, divisions: 4,
              label:      '${(a11y.textScaleFactor * 100).toInt()}%',
              onChanged:  notif.setTextScale,
              activeColor: AppColors.primary,
            ),
          ),
          SwitchListTile(title: const Text('Large Touch Targets'), value: a11y.largeTargets,      onChanged: notif.setLargeTargets,      activeColor: AppColors.primary),
          SwitchListTile(title: const Text('High Contrast Mode'),  value: a11y.useHighContrast,   onChanged: notif.setHighContrast,      activeColor: AppColors.primary),
          SwitchListTile(title: const Text('Reduce Motion'),        value: a11y.reduceMotion,      onChanged: notif.setReduceMotion,      activeColor: AppColors.primary),
          SwitchListTile(title: const Text('Audio Descriptions'),   value: a11y.audioDescriptions, onChanged: notif.setAudioDescriptions, activeColor: AppColors.primary),
          ListTile(
            title:    const Text('Colorblind Mode'),
            subtitle: Text(_labelForMode(a11y.colorblindMode)),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => showModalBottomSheet(
              context: context,
              builder: (_) => SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: AccessibilityMode.values.map((mode) => ListTile(
                    title: Text(_labelForMode(mode)),
                    trailing: a11y.colorblindMode == mode
                      ? Icon(Icons.check_rounded, color: AppColors.primary) : null,
                    onTap: () {
                      notif.setColorblindMode(mode);
                      Navigator.pop(context);
                    },
                  )).toList(),
                ),
              ),
            ),
          ),

          const Divider(),
          _SectionTitle('Content'),
          const ListTile(leading: Icon(Icons.download_rounded),    title: Text('Offline Content'), subtitle: Text('Manage downloaded museum packs'), trailing: Icon(Icons.chevron_right_rounded)),
          const ListTile(leading: Icon(Icons.language_rounded),    title: Text('Language'),         trailing: Icon(Icons.chevron_right_rounded)),

          const Divider(),
          _SectionTitle('About'),
          const ListTile(leading: Icon(Icons.info_outline_rounded),   title: Text('App Version'),   trailing: Text('1.0.0', style: TextStyle(color: Colors.grey))),
          const ListTile(leading: Icon(Icons.privacy_tip_outlined),   title: Text('Privacy Policy'), trailing: Icon(Icons.chevron_right_rounded)),
          const ListTile(leading: Icon(Icons.description_outlined),   title: Text('Terms of Service'), trailing: Icon(Icons.chevron_right_rounded)),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
    child: Text(text, style: Theme.of(context).textTheme.labelLarge
      ?.copyWith(color: AppColors.primary, letterSpacing: 0.5)),
  );
}
