// The Home tab: a greeting, then the home sections (recently added,
// favourites, playlists and so on) that can be changed in Settings.

import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:resonance/components/HomeScreen/home_screen_content.dart';
import 'package:resonance/components/MusicScreen/music_screen_tab_view.dart';
import 'package:resonance/components/finamp_icon.dart';
import 'package:resonance/menus/music_screen_drawer.dart';
import 'package:resonance/screens/settings_screen.dart';

String greetingFor(DateTime time) {
  final hour = time.hour;
  if (hour < 5) return "Late night";
  if (hour < 12) return "Good morning";
  if (hour < 18) return "Good afternoon";
  return "Good evening";
}

class HomeTabScreen extends StatefulWidget {
  const HomeTabScreen({super.key});

  @override
  State<HomeTabScreen> createState() => _HomeTabScreenState();
}

class _HomeTabScreenState extends State<HomeTabScreen> {
  final _refresh = MusicRefreshCallback();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const MusicScreenDrawer(),
      appBar: AppBar(
        toolbarHeight: 64,
        titleSpacing: 4,
        leading: Builder(
          builder: (context) => IconButton(
            tooltip: MaterialLocalizations.of(context).openAppDrawerTooltip,
            icon: const FinampIcon(32, 32),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: Text(
          greetingFor(DateTime.now()),
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: "Settings",
            icon: const Icon(TablerIcons.settings),
            onPressed: () => Navigator.of(context, rootNavigator: true).pushNamed(SettingsScreen.routeName),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: HomeScreenContent(refresh: _refresh),
    );
  }
}
