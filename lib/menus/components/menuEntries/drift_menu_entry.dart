import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:resonance/menus/components/menuEntries/menu_entry.dart';
import 'package:resonance/models/finamp_models.dart';
import 'package:resonance/models/jellyfin_models.dart';
import 'package:resonance/screens/drift_screen.dart';

import '../../../extensions/localizations.dart';
import '../../../services/finamp_settings_helper.dart';

/// Opens Drift, starting from this song.
class DriftMenuEntry extends ConsumerWidget implements HideableMenuEntry {
  final BaseItemDto baseItem;

  const DriftMenuEntry({super.key, required this.baseItem});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offline = ref.watch(finampSettingsProvider.isOffline);
    return MenuEntry(
      icon: TablerIcons.route,
      title: "Drift to another song",
      enabled: !offline,
      tooltip: offline ? context.l10n.notAvailableInOfflineMode : null,
      onTap: () {
        final navigator = Navigator.of(context);
        navigator.pop(); // close menu
        navigator.push(MaterialPageRoute<void>(builder: (_) => DriftScreen(start: baseItem)));
      },
    );
  }

  @override
  bool get isVisible => BaseItemDtoType.fromItem(baseItem) == BaseItemDtoType.track;
}
