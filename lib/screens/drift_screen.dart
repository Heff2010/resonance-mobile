// Drift: a playlist that travels from one song to another, made by the
// Resonance plugin. Pick an end song, a length, then play it or save it.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:get_it/get_it.dart';
import 'package:resonance/components/global_snackbar.dart';
import 'package:resonance/models/finamp_models.dart';
import 'package:resonance/models/jellyfin_models.dart';
import 'package:resonance/services/jellyfin_api_helper.dart';
import 'package:resonance/services/queue_service.dart';
import 'package:resonance/services/resonance_gateway.dart';

const driftLengths = [10, 20, 30, 50];

class DriftScreen extends StatefulWidget {
  const DriftScreen({super.key, required this.start});

  final BaseItemDto start;

  static Future<void> open(BuildContext context, BaseItemDto start) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DriftScreen(start: start)));

  @override
  State<DriftScreen> createState() => _DriftScreenState();
}

class _DriftScreenState extends State<DriftScreen> {
  final _gateway = GetIt.instance<ResonanceGateway>();
  final _search = TextEditingController();
  Timer? _debounce;

  List<ResonanceSong> _results = [];
  bool _searching = false;
  ResonanceSong? _end;
  int _length = 20;
  bool _working = false;
  String? _error;
  // The last Drift made, so "Save as playlist" saves the same songs you played.
  List<BaseItemDto>? _cache;
  String? _cacheKey;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onQueryChanged(String text) {
    _debounce?.cancel();
    final query = text.trim();
    if (query.length < 2) {
      setState(() {
        _results = [];
        _searching = false;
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
      setState(() => _results = results.where((s) => s.id != widget.start.id.raw).toList());
    } on ResonanceException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<List<BaseItemDto>?> _makeDrift() async {
    final end = _end;
    if (end == null) return null;
    final key = "${end.id}/$_length";
    if (_cacheKey == key && _cache != null) return _cache;
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      final songs = await _gateway.drift(widget.start.id.raw, end.id, count: _length);
      final items = await GetIt.instance<JellyfinApiHelper>().getItemsInOrder(
        songs.map((s) => BaseItemId(s.id)).toList(),
      );
      if (items.isEmpty) throw const ResonanceException("Resonance couldn't find songs for that Drift.");
      _cache = items;
      _cacheKey = key;
      return items;
    } on ResonanceException catch (e) {
      if (mounted) setState(() => _error = e.message);
      return null;
    } catch (e) {
      if (mounted) setState(() => _error = "Something went wrong: $e");
      return null;
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  String get _driftName => "Drift: ${widget.start.name ?? "?"} to ${_end?.name ?? "?"}";

  Future<void> _play() async {
    final items = await _makeDrift();
    if (items == null) return;
    await GetIt.instance<QueueService>().startPlayback(
      items: items,
      source: QueueItemSource.rawId(
        type: QueueItemSourceType.trackMix,
        name: QueueItemSourceName(type: QueueItemSourceNameType.preTranslated, pretranslatedName: _driftName),
        id: widget.start.id.raw,
        item: widget.start,
      ),
      order: FinampPlaybackOrder.linear,
    );
    GlobalSnackbar.message((_) => "Playing a ${items.length}-song Drift.", isConfirmation: true);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _save() async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => PlaylistNameDialog(initial: _driftName),
    );
    if (name == null) return;
    final items = await _makeDrift();
    if (items == null) return;
    try {
      final playlist = await _gateway.savePlaylist(name, items.map((i) => i.id.raw).toList());
      GlobalSnackbar.message((_) => "Saved \"${playlist.name}\" with ${playlist.count} songs.", isConfirmation: true);
    } on ResonanceException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ready = _end != null && !_working;
    return Scaffold(
      appBar: AppBar(title: const Text("Drift")),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(
                "A playlist that travels from one song to another, one step at a time.",
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
            _SongRow(
              label: "From",
              title: widget.start.name ?? "",
              subtitle: widget.start.artists?.join(", ") ?? widget.start.albumArtist,
            ),
            _SongRow(
              label: "To",
              title: _end?.name ?? "Search for a song below",
              subtitle: _end?.artist,
              muted: _end == null,
              onClear: _end == null ? null : () => setState(() => _end = null),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Row(
                children: [
                  Text("Songs", style: theme.textTheme.titleSmall),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SegmentedButton<int>(
                      segments: [for (final n in driftLengths) ButtonSegment(value: n, label: Text("$n"))],
                      selected: {_length},
                      showSelectedIcon: false,
                      onSelectionChanged: (value) => setState(() => _length = value.first),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: ready ? _play : null,
                      icon: _working
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(TablerIcons.player_play_filled),
                      label: const Text("Play"),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: ready ? _save : null,
                      icon: const Icon(TablerIcons.playlist_add),
                      label: const Text("Save as playlist"),
                    ),
                  ),
                ],
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: TextField(
                controller: _search,
                onChanged: _onQueryChanged,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  prefixIcon: const Icon(TablerIcons.search),
                  hintText: "Song to drift to",
                  border: const OutlineInputBorder(),
                  suffixIcon: _searching
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                        )
                      : null,
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: _results.length,
                itemBuilder: (context, index) {
                  final song = _results[index];
                  final pending = song.analysis == "pending" || song.analysis == "unknown";
                  return ListTile(
                    title: Text(song.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(
                      [song.artist, if (pending) "not analyzed yet"].nonNulls.join(" · "),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    selected: _end?.id == song.id,
                    enabled: !pending,
                    trailing: _end?.id == song.id ? const Icon(TablerIcons.check) : null,
                    onTap: () {
                      FocusScope.of(context).unfocus();
                      setState(() {
                        _end = song;
                        _error = null;
                      });
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SongRow extends StatelessWidget {
  const _SongRow({required this.label, required this.title, this.subtitle, this.muted = false, this.onClear});

  final String label;
  final String title;
  final String? subtitle;
  final bool muted;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: SizedBox(
        width: 44,
        child: Text(label, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary)),
      ),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: muted ? TextStyle(color: theme.colorScheme.onSurfaceVariant) : null,
      ),
      subtitle: subtitle == null ? null : Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: onClear == null ? null : IconButton(icon: const Icon(TablerIcons.x), onPressed: onClear),
    );
  }
}

class PlaylistNameDialog extends StatefulWidget {
  const PlaylistNameDialog({required this.initial});
  final String initial;

  @override
  State<PlaylistNameDialog> createState() => _PlaylistNameDialogState();
}

class _PlaylistNameDialogState extends State<PlaylistNameDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Save as playlist"),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: const InputDecoration(labelText: "Playlist name"),
        textInputAction: TextInputAction.done,
        onSubmitted: (value) {
          final name = value.trim();
          if (name.isNotEmpty) Navigator.pop(context, name);
        },
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
        FilledButton(
          onPressed: () {
            final name = _controller.text.trim();
            if (name.isNotEmpty) Navigator.pop(context, name);
          },
          child: const Text("Save"),
        ),
      ],
    );
  }
}
