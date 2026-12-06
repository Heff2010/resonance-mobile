// Settings for Keep playing: when the queue runs out, Resonance adds more
// songs that fit, so the music doesn't stop.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:resonance/l10n/app_localizations.dart';
import 'package:resonance/models/finamp_models.dart';
import 'package:resonance/services/finamp_settings_helper.dart';
import 'package:resonance/services/radio_service_helper.dart';

/// The ways Keep playing can pick songs, best first.
const keepPlayingModes = [
  RadioMode.continuous,
  RadioMode.similar,
  RadioMode.albumMix,
  RadioMode.reshuffle,
  RadioMode.random,
];

class KeepPlayingSettings extends ConsumerWidget {
  const KeepPlayingSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(finampSettingsProvider.radioEnabled);
    final mode = ref.watch(finampSettingsProvider.radioMode);
    final l10n = AppLocalizations.of(context)!;

    return Column(
      children: [
        SwitchListTile.adaptive(
          title: const Text("Keep playing"),
          subtitle: const Text("When the queue ends, keep adding songs that fit what you were listening to."),
          value: enabled,
          onChanged: (value) => toggleRadio(value),
        ),
        ListTile(
          enabled: enabled,
          title: const Text("How to pick songs"),
          subtitle: Text(l10n.radioModeOptionName(mode.name)),
          trailing: const Icon(Icons.expand_more),
          onTap: () => showModalBottomSheet<void>(
            context: context,
            useSafeArea: true,
            showDragHandle: true,
            builder: (context) => SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final option in keepPlayingModes)
                    ListTile(
                      leading: Icon(option == mode ? Icons.radio_button_checked : Icons.radio_button_unchecked),
                      title: Text(l10n.radioModeOptionName(option.name)),
                      subtitle: Text(l10n.radioModeDescription(option.name)),
                      onTap: () {
                        FinampSetters.setRadioMode(option);
                        invalidateRadioCache();
                        Navigator.of(context).pop();
                      },
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
