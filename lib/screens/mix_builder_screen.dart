// Make a Mix from one song, like the web player's Mix page: choose how many
// songs, look at what Resonance picked, then play it, add it to the queue or
// save it as a playlist on the server.

import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:get_it/get_it.dart';
import 'package:resonance/components/global_snackbar.dart';
import 'package:resonance/models/finamp_models.dart';
import 'package:resonance/models/jellyfin_models.dart';
import 'package:resonance/models/music_slices.dart';
import 'package:resonance/screens/drift_screen.dart' show PlaylistNameDialog;
import 'package:resonance/services/jellyfin_api_helper.dart';
import 'package:resonance/services/queue_service.dart';
import 'package:resonance/services/resonance_gateway.dart';

/// Same choices as the web player.
const mixLengths = [25, 50, 100, 200];

class MixBuilderScreen extends StatefulWidget {
  const MixBuilderScreen({super.key, required this.seed});

  final BaseItemDto seed;

  static Future<void> open(BuildContext context, BaseItemDto seed) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => MixBuilderScreen(seed: seed)));

  @override
  State<MixBuilderScreen> createState() => _MixBuilderScreenState();
}

class _MixBuilderScreenState extends State<MixBuilderScreen> {
  int _length = 50;
  bool _working = false;
  bool _saving = false;
  String? _error;
  List<BaseItemDto> _songs = [];

  String get _name => "Mix: ${widget.seed.name ?? "?"}";

  QueueItemSource get _source => QueueItemSource.rawId(
    type: QueueItemSourceType.trackMix,
    name: QueueItemSourceName(type: QueueItemSourceNameType.preTranslated, pretranslatedName: _name),
    id: widget.seed.id.raw,
    item: widget.seed,
  );

  @override
  void initState() {
    super.initState();
    _make();
  }

  Future<void> _make() async {
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      final mix = await GetIt.instance<JellyfinApiHelper>().getInstantMix(widget.seed, limit: _length) ?? [];
      // The seed song always comes first, as on the web.
      final songs = [widget.seed, ...mix.where((s) => s.id != widget.seed.id)].take(_length).toList();
      if (mounted) setState(() => _songs = songs);
    } catch (e) {
      if (mounted) setState(() => _error = e is ResonanceException ? e.message : "Something went wrong: $e");
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _play() async {
    await GetIt.instance<QueueService>().startPlayback(
      items: _songs,
      source: _source,
      order: FinampPlaybackOrder.linear,
    );
    GlobalSnackbar.message((_) => "Playing a ${_songs.length}-song Mix.", isConfirmation: true);
  }

  Future<void> _addToQueue() async {
    await GetIt.instance<QueueService>().addToQueue(PlayableSlice.simple(_songs, _source));
    GlobalSnackbar.message((_) => "Added ${_songs.length} songs to the queue.", isConfirmation: true);
  }

  Future<void> _save() async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => PlaylistNameDialog(initial: _name),
    );
    if (name == null) return;
    setState(() => _saving = true);
    try {
      final playlist = await GetIt.instance<ResonanceGateway>().savePlaylist(
        name,
        _songs.map((s) => s.id.raw).toList(),
      );
      GlobalSnackbar.message((_) => "Saved \"${playlist.name}\" with ${playlist.count} songs.", isConfirmation: true);
    } on ResonanceException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _duration() {
    final ticks = _songs.fold<int>(0, (sum, s) => sum + (s.runTimeTicks ?? 0));
    final minutes = ticks ~/ (10000000 * 60);
    return minutes >= 60 ? "${minutes ~/ 60} hr ${minutes % 60} min" : "$minutes min";
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ready = _songs.isNotEmpty && !_working;
    return Scaffold(
      appBar: AppBar(title: Text(_name, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Row(
              children: [
                Text("Songs", style: theme.textTheme.titleSmall),
                const SizedBox(width: 12),
                Expanded(
                  child: SegmentedButton<int>(
                    segments: [for (final n in mixLengths) ButtonSegment(value: n, label: Text("$n"))],
                    selected: {_length},
                    showSelectedIcon: false,
                    onSelectionChanged: _working
                        ? null
                        : (value) {
                            setState(() => _length = value.first);
                            _make();
                          },
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: ready ? _play : null,
                  icon: const Icon(TablerIcons.player_play_filled),
                  label: const Text("Play"),
                ),
                OutlinedButton.icon(
                  onPressed: ready ? _addToQueue : null,
                  icon: const Icon(TablerIcons.playlist),
                  label: const Text("Add to queue"),
                ),
                OutlinedButton.icon(
                  onPressed: ready && !_saving ? _save : null,
                  icon: _saving
                      ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(TablerIcons.playlist_add),
                  label: const Text("Save as playlist"),
                ),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            ),
          if (_songs.isNotEmpty && !_working)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Text(
                "${_songs.length} songs · ${_duration()}"
                "${_songs.length < _length ? " (that's all Resonance found)" : ""}",
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
          Expanded(
            child: _working
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 16),
                    itemCount: _songs.length,
                    itemBuilder: (context, index) {
                      final song = _songs[index];
                      return ListTile(
                        dense: true,
                        leading: SizedBox(
                          width: 28,
                          child: Text(
                            "${index + 1}",
                            textAlign: TextAlign.right,
                            style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                          ),
                        ),
                        title: Text(song.name ?? "", maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text(
                          [song.albumArtist, song.album].nonNulls.join(" · "),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
