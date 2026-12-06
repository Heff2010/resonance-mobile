// Theme picker with the web player's four choices: Dark, Black, Light and
// Match my system. "Black" is the dark theme with a pure black background.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:resonance/services/finamp_settings_helper.dart';

enum ResonanceTheme { dark, black, light, system }

ResonanceTheme currentResonanceTheme(ThemeMode mode, bool amoled) => switch (mode) {
  ThemeMode.dark => amoled ? ResonanceTheme.black : ResonanceTheme.dark,
  ThemeMode.light => ResonanceTheme.light,
  ThemeMode.system => ResonanceTheme.system,
};

void applyResonanceTheme(ResonanceTheme theme) {
  switch (theme) {
    case ResonanceTheme.dark:
      FinampSetters.setThemeMode(ThemeMode.dark);
      FinampSetters.setAmoledTheme(false);
    case ResonanceTheme.black:
      FinampSetters.setThemeMode(ThemeMode.dark);
      FinampSetters.setAmoledTheme(true);
    case ResonanceTheme.light:
      FinampSetters.setThemeMode(ThemeMode.light);
      FinampSetters.setAmoledTheme(false);
    case ResonanceTheme.system:
      FinampSetters.setThemeMode(ThemeMode.system);
  }
}

class ResonanceThemePicker extends ConsumerWidget {
  const ResonanceThemePicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = currentResonanceTheme(
      ref.watch(finampSettingsProvider.themeMode),
      ref.watch(finampSettingsProvider.amoledTheme),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Theme", style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<ResonanceTheme>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: ResonanceTheme.dark, label: Text("Dark")),
                ButtonSegment(value: ResonanceTheme.black, label: Text("Black")),
                ButtonSegment(value: ResonanceTheme.light, label: Text("Light")),
                ButtonSegment(value: ResonanceTheme.system, label: Text("System")),
              ],
              selected: {current},
              onSelectionChanged: (selection) => applyResonanceTheme(selection.first),
            ),
          ),
        ],
      ),
    );
  }
}
