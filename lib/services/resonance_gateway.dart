// Resonance gateway: the /Resonance/... endpoints the Resonance Jellyfin
// plugin adds to the user's Jellyfin server (Mix, Drift, Search, Playlists).
// The app never talks to the Resonance engine directly; Jellyfin's own
// sign-in token is all it needs.

import 'dart:async';
import 'dart:convert';

import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;
import 'package:logging/logging.dart';
import 'package:resonance/services/finamp_user_helper.dart';

final _log = Logger("ResonanceGateway");

/// A song as the gateway returns it. [id] is a Jellyfin item id.
class ResonanceSong {
  const ResonanceSong({
    required this.id,
    required this.name,
    this.artist,
    this.album,
    this.durationSeconds,
    this.score,
    this.analysis,
  });

  final String id;
  final String name;
  final String? artist;
  final String? album;
  final int? durationSeconds;

  /// Similarity, only on Mix and Drift results. Higher is closer.
  final double? score;

  /// Only on search results: "analyzed", "pending" or "unknown".
  final String? analysis;

  factory ResonanceSong.fromJson(Map<String, dynamic> json) => ResonanceSong(
    id: _read(json, "Id") as String,
    name: (_read(json, "Name") as String?) ?? "",
    artist: _read(json, "Artist") as String?,
    album: _read(json, "Album") as String?,
    durationSeconds: (_read(json, "DurationSeconds") as num?)?.toInt(),
    score: (_read(json, "Score") as num?)?.toDouble(),
    analysis: _read(json, "Analysis") as String?,
  );
}

/// What `GET /Resonance/Status` says about the plugin and the engine.
class ResonanceStatus {
  const ResonanceStatus({
    required this.pluginVersion,
    required this.gatewayVersion,
    required this.engineOnline,
    this.tracks,
    this.analyzed,
    this.error,
  });

  final String? pluginVersion;
  final int? gatewayVersion;
  final bool engineOnline;
  final int? tracks;
  final int? analyzed;
  final String? error;

  factory ResonanceStatus.fromJson(Map<String, dynamic> json) => ResonanceStatus(
    pluginVersion: _read(json, "PluginVersion") as String?,
    gatewayVersion: (_read(json, "GatewayVersion") as num?)?.toInt(),
    engineOnline: (_read(json, "EngineOnline") as bool?) ?? false,
    tracks: (_read(json, "Tracks") as num?)?.toInt(),
    analyzed: (_read(json, "Analyzed") as num?)?.toInt(),
    error: _read(json, "Error") as String?,
  );
}

/// A saved playlist, from `POST /Resonance/Playlists`.
class ResonancePlaylist {
  const ResonancePlaylist({required this.id, required this.name, required this.count});
  final String id;
  final String name;
  final int count;
}

/// Why a gateway call failed, in words that can be shown to a person.
class ResonanceException implements Exception {
  const ResonanceException(this.message, {this.statusCode, this.pluginMissing = false});

  final String message;
  final int? statusCode;

  /// True when the server has no Resonance plugin at all.
  final bool pluginMissing;

  @override
  String toString() => message;
}

const pluginMissingMessage =
    "This needs the Resonance plugin on your Jellyfin server. Install it from the Resonance plugin catalog, then restart Jellyfin.";

/// JSON names are PascalCase, but read them case-insensitively like the plugin does.
Object? _read(Map<String, dynamic> json, String key) {
  if (json.containsKey(key)) return json[key];
  final lower = key.toLowerCase();
  for (final entry in json.entries) {
    if (entry.key.toLowerCase() == lower) return entry.value;
  }
  return null;
}

class ResonanceGateway {
  ResonanceGateway({http.Client? client, Uri Function()? baseUri, Map<String, String> Function()? headers})
    : _client = client ?? http.Client(),
      _baseUri = baseUri ?? _currentUserBaseUri,
      _headers = headers ?? _currentUserHeaders;

  final http.Client _client;
  final Uri Function() _baseUri;
  final Map<String, String> Function() _headers;

  static const timeout = Duration(seconds: 30);

  /// The last status we saw, or null if we haven't asked yet.
  ResonanceStatus? lastStatus;

  /// Null until we know; false once the server answered that it has no
  /// Resonance endpoints.
  bool? get pluginInstalled => _pluginInstalled;
  set pluginInstalled(bool? value) {
    _pluginInstalled = value;
    _checkedAt = DateTime.now();
  }

  bool? _pluginInstalled;
  DateTime? _checkedAt;

  /// True if the plugin was missing within the last 10 minutes, so callers
  /// can skip straight to a fallback. After that we ask again, in case it
  /// was installed in the meantime.
  bool get recentlyMissing =>
      _pluginInstalled == false &&
      _checkedAt != null &&
      DateTime.now().difference(_checkedAt!) < const Duration(minutes: 10);

  static Uri _currentUserBaseUri() => Uri.parse(GetIt.instance<FinampUserHelper>().currentUser!.baseURL);
  static Map<String, String> _currentUserHeaders() => GetIt.instance<FinampUserHelper>().authorizationHeaders;

  Uri _uri(List<String> path, [Map<String, String>? query]) {
    final base = _baseUri();
    return base.replace(
      pathSegments: [...base.pathSegments.where((s) => s.isNotEmpty), "Resonance", ...path],
      queryParameters: query,
    );
  }

  Future<dynamic> _send(String method, List<String> path, {Map<String, String>? query, Object? body}) async {
    final request = http.Request(method, _uri(path, query));
    request.headers.addAll(_headers());
    if (body != null) {
      request.headers["Content-Type"] = "application/json";
      request.body = jsonEncode(body);
    }
    final http.Response response;
    try {
      response = await http.Response.fromStream(await _client.send(request).timeout(timeout));
    } on TimeoutException {
      throw const ResonanceException("Your Jellyfin server took too long to answer. Try again in a moment.");
    } catch (e) {
      _log.warning("Gateway request failed: $e");
      throw const ResonanceException("Couldn't reach your Jellyfin server. Check your connection and try again.");
    }

    dynamic decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(utf8.decode(response.bodyBytes));
      } catch (_) {
        decoded = null;
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) return decoded;

    final serverMessage = decoded is Map<String, dynamic> ? _read(decoded, "Error") as String? : null;
    // A 404 with no {"Error": ...} body means the endpoint doesn't exist: no plugin.
    if (response.statusCode == 404 && serverMessage == null) {
      pluginInstalled = false;
      throw const ResonanceException(pluginMissingMessage, statusCode: 404, pluginMissing: true);
    }
    throw ResonanceException(
      serverMessage ??
          switch (response.statusCode) {
            401 => "Your Jellyfin sign-in has expired. Sign in again.",
            409 => "Resonance hasn't analyzed this song yet. Try again later, or pick another song.",
            _ => "Resonance couldn't do that (error ${response.statusCode}).",
          },
      statusCode: response.statusCode,
    );
  }

  /// Checks that the plugin is installed and whether the engine is reachable.
  Future<ResonanceStatus> status() async {
    final json = await _send("GET", ["Status"]) as Map<String, dynamic>;
    pluginInstalled = true;
    return lastStatus = ResonanceStatus.fromJson(json);
  }

  /// Like [status], but never throws. Returns null if the plugin is missing
  /// or the server can't be reached.
  Future<ResonanceStatus?> tryStatus() async {
    try {
      return await status();
    } catch (e) {
      _log.info("Resonance status check failed: $e");
      return null;
    }
  }

  /// Songs that sound like [seedId], seed first.
  Future<List<ResonanceSong>> mix(String seedId, {int count = 50}) async {
    final json = await _send("POST", ["Mix"], body: {"SeedId": seedId, "Count": count.clamp(1, 500)});
    pluginInstalled = true;
    return _songs(json);
  }

  /// A playlist that travels from [startId] to [endId], start first and end last.
  Future<List<ResonanceSong>> drift(String startId, String endId, {int count = 20}) async {
    if (startId == endId) {
      throw const ResonanceException("Pick a different song to drift to.");
    }
    final json = await _send(
      "POST",
      ["Drift"],
      body: {"StartId": startId, "EndId": endId, "Count": count.clamp(2, 500)},
    );
    pluginInstalled = true;
    return _songs(json);
  }

  /// Songs whose title matches [query], for picking a song.
  Future<List<ResonanceSong>> search(String query, {int limit = 20}) async {
    final json = await _send("GET", ["Search"], query: {"query": query, "limit": "${limit.clamp(1, 50)}"});
    pluginInstalled = true;
    return _songs(json);
  }

  /// Saves [itemIds], in order, as a new Jellyfin playlist for the signed-in user.
  Future<ResonancePlaylist> savePlaylist(String name, List<String> itemIds) async {
    if (name.trim().isEmpty) throw const ResonanceException("Give the playlist a name.");
    final json =
        await _send("POST", ["Playlists"], body: {"Name": name.trim(), "ItemIds": itemIds}) as Map<String, dynamic>;
    return ResonancePlaylist(
      id: _read(json, "Id") as String,
      name: (_read(json, "Name") as String?) ?? name,
      count: (_read(json, "Count") as num?)?.toInt() ?? itemIds.length,
    );
  }

  static List<ResonanceSong> _songs(dynamic json) {
    final items = json is Map<String, dynamic> ? _read(json, "Items") : null;
    if (items is! List) return [];
    return items.whereType<Map<String, dynamic>>().map(ResonanceSong.fromJson).toList();
  }
}
