// The Mix tab: start a Mix or a Drift from any song, or from what's playing.
// Both come from the Resonance plugin on the Jellyfin server.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:get_it/get_it.dart';
import 'package:resonance/color_schemes.g.dart';
import 'package:resonance/components/global_snackbar.dart';
import 'package:resonance/models/finamp_models.dart';
import 'package:resonance/models/jellyfin_models.dart';
import 'package:resonance/screens/drift_screen.dart';
import 'package:resonance/screens/mix_builder_screen.dart';
import 'package:resonance/services/jellyfin_api_helper.dart';
import 'package:resonance/services/queue_service.dart';
import 'package:resonance/services/resonance_gateway.dart';

class MixScreen extends StatefulWidget {
  const MixScreen({super.key});

  @override
  State<MixScreen> createState() => _MixScreenState();
}

class _MixScreenState extends State<MixScreen> {
  final _gateway = GetIt.instance<ResonanceGateway>();
  final _queueService = GetIt.instance<QueueService>();
  final _search = TextEditingController();
  Timer? _debounce;

  List<ResonanceSong> _results = [];
  bool _searching = false;
  String? _error;
  ResonanceStatus? _status;
  bool _statusChecked = false;
  String? _busyId;

  @override
  void initState() {
    super.initState();
    unawaited(_checkStatus());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _checkStatus() async {
    final status = await _gateway.tryStatus();
    if (!mounted) return;
    setState(() {
      _status = status;
      _statusChecked = true;
    });
  }

  void _onQueryChanged(String text) {
    _debounce?.cancel();
    final query = text.trim();
    if (query.length < 2) {
      setState(() {
        _results = [];
        _searching = false;
        _error = null;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 300), () => _runSearch(query));
  }

  Future<void> _runSearch(String query) async {
    setState(() {
      _searching = true;
      _error = null;
    });
    try {
      final results = await _gateway.search(query, limit: 25);
      if (!mounted || _search.text.trim() != query) return;
      setState(() => _results = results);
    } on ResonanceException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<BaseItemDto> _itemFor(String id) => GetIt.instance<JellyfinApiHelper>().getItemById(BaseItemId(id));

  Future<void> _startMix(String id) async {
    setState(() => _busyId = id);
    try {
      final item = await _itemFor(id);
      if (!mounted) return;
      setState(() => _busyId = null);
      await MixBuilderScreen.open(context, item);
    } catch (e) {
      GlobalSnackbar.error(e);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _startDrift(String id) async {
    setState(() => _busyId = id);
    try {
      final item = await _itemFor(id);
      if (!mounted) return;
      setState(() => _busyId = null);
      await DriftScreen.open(context, item);
    } catch (e) {
      GlobalSnackbar.error(e);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: Text("Mix", style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          if (_statusChecked && _status == null)
            _Notice(icon: TablerIcons.plug_connected_x, text: pluginMissingMessage, color: scheme.error),
          StreamBuilder<FinampQueueInfo?>(
            stream: _queueService.getQueueStream(),
            initialData: _queueService.getQueue(),
            builder: (context, snapshot) {
              final current = snapshot.data?.currentTrack;
              if (current == null) return const SizedBox.shrink();
              final item = current.baseItem;
              return _FeatureCard(
                color: scheme.primary,
                icon: TablerIcons.player_play,
                title: "From what's playing",
                subtitle: "${item.name ?? ""}${item.albumArtist != null ? " · ${item.albumArtist}" : ""}",
                actions: [
                  FilledButton.icon(
                    onPressed: _busyId != null ? null : () => MixBuilderScreen.open(context, item),
                    icon: const Icon(TablerIcons.wave_sine, size: 18),
                    label: const Text("Mix"),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busyId != null ? null : () => DriftScreen.open(context, item),
                    icon: const Icon(TablerIcons.route, size: 18),
                    label: const Text("Drift"),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          _FeatureCard(
            color: scheme.primary,
            icon: TablerIcons.wave_sine,
            title: "Mix",
            subtitle:
                "Pick a song and Resonance finds songs that sound like it. Play it, queue it or save it as a playlist.",
          ),
          const SizedBox(height: 8),
          _FeatureCard(
            color: driftColor,
            icon: TablerIcons.route,
            title: "Drift",
            subtitle: "Pick a start and an end song. Drift glides from one to the other.",
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _search,
            onChanged: _onQueryChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              filled: true,
              prefixIcon: const Icon(TablerIcons.search),
              hintText: "Find a song to start from",
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              suffixIcon: _searching
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 8),
          if (_error != null) _Notice(icon: TablerIcons.alert_circle, text: _error!, color: scheme.error),
          for (final song in _results)
            ListTile(
              contentPadding: const EdgeInsets.only(left: 4),
              title: Text(song.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(
                [song.artist, song.album].whereType<String>().where((s) => s.isNotEmpty).join(" · "),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
              onTap: _busyId != null ? null : () => _startMix(song.id),
              trailing: _busyId == song.id
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: "Mix from this song",
                          icon: Icon(TablerIcons.wave_sine, color: scheme.primary),
                          onPressed: _busyId != null ? null : () => _startMix(song.id),
                        ),
                        IconButton(
                          tooltip: "Drift from this song",
                          icon: const Icon(TablerIcons.route, color: driftColor),
                          onPressed: _busyId != null ? null : () => _startDrift(song.id),
                        ),
                      ],
                    ),
            ),
        ],
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.color,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actions = const [],
  });

  final Color color;
  final IconData icon;
  final String title;
  final String subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.alphaBlend(color.withValues(alpha: 0.18), scheme.surfaceContainer), scheme.surfaceContainer],
          stops: const [0, 0.6],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 26),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: TextStyle(color: scheme.onSurfaceVariant)),
                  ],
                ),
              ),
            ],
          ),
          if (actions.isNotEmpty) ...[const SizedBox(height: 12), Wrap(spacing: 8, runSpacing: 8, children: actions)],
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text, required this.color});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
