// The app's main frame: four tabs along the bottom (Home, Library, Mix,
// Search) with the mini player sitting just above them.
//
// Each tab keeps its own page history, so opening an album in Library and
// switching to Home and back puts you on the same album.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:resonance/components/now_playing_bar.dart';
import 'package:resonance/main.dart' show appRoutes;
import 'package:resonance/models/finamp_models.dart';
import 'package:resonance/screens/home_tab_screen.dart';
import 'package:resonance/screens/mix_screen.dart';
import 'package:resonance/screens/music_screen.dart';
import 'package:resonance/screens/splash_screen.dart';

/// Lets widgets know they are drawn inside one of the shell's tabs.
class ResonanceShellScope extends InheritedWidget {
  const ResonanceShellScope({super.key, required super.child});

  static bool isInside(BuildContext context) => context.getInheritedWidgetOfExactType<ResonanceShellScope>() != null;

  @override
  bool updateShouldNotify(ResonanceShellScope oldWidget) => false;
}

enum ResonanceTab { home, library, mix, search }

class ResonanceShell extends StatefulWidget {
  const ResonanceShell({super.key});

  /// Switches tabs from anywhere inside the shell, e.g. a "Start a Mix" card
  /// on Home.
  static void showTab(BuildContext context, ResonanceTab tab) =>
      context.findAncestorStateOfType<_ResonanceShellState>()?._select(tab.index);

  @override
  State<ResonanceShell> createState() => _ResonanceShellState();
}

class _ResonanceShellState extends State<ResonanceShell> {
  int _index = 0;
  final _navigatorKeys = List.generate(ResonanceTab.values.length, (_) => GlobalKey<NavigatorState>());
  // Tabs are only built the first time they're opened.
  final _visited = <int>{0};

  Widget _rootFor(ResonanceTab tab) => switch (tab) {
    ResonanceTab.home => const HomeTabScreen(),
    ResonanceTab.library => const MusicScreen(hideHomeTab: true),
    ResonanceTab.mix => const MixScreen(),
    ResonanceTab.search => const MusicScreen(hideHomeTab: true, searchMode: true, initialTab: ContentType.tracks),
  };

  void _select(int index) {
    if (index == _index) {
      // Tapping the current tab again goes back to its first page.
      _navigatorKeys[index].currentState?.popUntil((route) => route.isFirst);
      return;
    }
    setState(() {
      _index = index;
      _visited.add(index);
    });
  }

  Route<dynamic>? _onGenerateRoute(ResonanceTab tab, RouteSettings settings) {
    final name = settings.name;
    // The tab's own first page. The splash and "music" routes also lead back
    // here, so code that "goes home" inside a tab lands on the tab's start.
    if (name == null ||
        name == Navigator.defaultRouteName ||
        name == MusicScreen.routeName ||
        name == SplashScreen.routeName) {
      return MaterialPageRoute<void>(settings: settings, builder: (_) => _rootFor(tab));
    }
    final builder = appRoutes[name];
    if (builder == null) return null;
    return MaterialPageRoute<dynamic>(settings: settings, builder: builder);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final navigator = _navigatorKeys[_index].currentState;
        if (navigator != null && navigator.canPop()) {
          await navigator.maybePop();
        } else if (_index != 0) {
          _select(0);
        } else {
          // Nothing left to go back to: leave the app, as Android expects.
          await SystemNavigator.pop();
        }
      },
      child: Scaffold(
        body: ResonanceShellScope(
          child: IndexedStack(
            index: _index,
            children: [
              for (final tab in ResonanceTab.values)
                _visited.contains(tab.index)
                    ? HeroControllerScope.none(
                        child: Navigator(
                          key: _navigatorKeys[tab.index],
                          onGenerateRoute: (settings) => _onGenerateRoute(tab, settings),
                        ),
                      )
                    : const SizedBox.shrink(),
            ],
          ),
        ),
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const NowPlayingBar(inShell: true),
            NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: _select,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              height: 64,
              destinations: [
                NavigationDestination(
                  icon: const Icon(TablerIcons.home),
                  selectedIcon: const Icon(TablerIcons.home_filled),
                  label: _label(context, ResonanceTab.home),
                ),
                NavigationDestination(
                  icon: const Icon(TablerIcons.books),
                  label: _label(context, ResonanceTab.library),
                ),
                NavigationDestination(
                  icon: const Icon(TablerIcons.wave_sine),
                  label: _label(context, ResonanceTab.mix),
                ),
                NavigationDestination(
                  icon: const Icon(TablerIcons.search),
                  label: _label(context, ResonanceTab.search),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _label(BuildContext context, ResonanceTab tab) => switch (tab) {
    ResonanceTab.home => "Home",
    ResonanceTab.library => "Library",
    ResonanceTab.mix => "Mix",
    ResonanceTab.search => "Search",
  };
}
