import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:resonance/services/resonance_gateway.dart';

ResonanceGateway gatewayWith(
  Future<http.Response> Function(http.Request) handler, {
  String base = "http://jf.test:8096",
}) {
  return ResonanceGateway(
    client: MockClient(handler),
    baseUri: () => Uri.parse(base),
    headers: () => {"Authorization": 'MediaBrowser Token="abc"'},
  );
}

http.Response jsonResponse(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status, headers: {"content-type": "application/json"});

void main() {
  test("mix sends the seed and count and keeps the order", () async {
    late http.Request seen;
    final gateway = gatewayWith((request) async {
      seen = request;
      return jsonResponse({
        "Requested": 3,
        "Items": [
          {"Id": "a", "Name": "Seed", "Artist": "X", "DurationSeconds": 200, "Score": 1.0},
          {"Id": "b", "Name": "Two", "Score": 0.9},
          {"Id": "c", "Name": "Three", "Score": 0.8},
        ],
      });
    });

    final songs = await gateway.mix("a", count: 3);

    expect(seen.method, "POST");
    expect(seen.url.toString(), "http://jf.test:8096/Resonance/Mix");
    expect(seen.headers["Authorization"], 'MediaBrowser Token="abc"');
    expect(jsonDecode(seen.body), {"SeedId": "a", "Count": 3});
    expect(songs.map((s) => s.id), ["a", "b", "c"]);
    expect(songs.first.durationSeconds, 200);
    expect(songs[1].score, 0.9);
    expect(gateway.pluginInstalled, isTrue);
  });

  test("keeps a Jellyfin base path such as /jellyfin", () async {
    late Uri url;
    final gateway = gatewayWith((request) async {
      url = request.url;
      return jsonResponse({"Items": <Object>[]});
    }, base: "https://example.test/jellyfin/");

    await gateway.search("hello", limit: 5);

    expect(url.path, "/jellyfin/Resonance/Search");
    expect(url.queryParameters, {"query": "hello", "limit": "5"});
  });

  test("drift sends start, end and count", () async {
    late http.Request seen;
    final gateway = gatewayWith((request) async {
      seen = request;
      return jsonResponse({
        "Items": [
          {"Id": "s", "Name": "Start"},
          {"Id": "e", "Name": "End"},
        ],
      });
    });

    final songs = await gateway.drift("s", "e", count: 2);

    expect(seen.url.path, "/Resonance/Drift");
    expect(jsonDecode(seen.body), {"StartId": "s", "EndId": "e", "Count": 2});
    expect(songs.map((s) => s.id), ["s", "e"]);
  });

  test("drift to the same song fails before asking the server", () async {
    var called = false;
    final gateway = gatewayWith((request) async {
      called = true;
      return jsonResponse({});
    });

    await expectLater(gateway.drift("x", "x"), throwsA(isA<ResonanceException>()));
    expect(called, isFalse);
  });

  test("a bare 404 means the plugin is missing", () async {
    final gateway = gatewayWith((request) async => http.Response("", 404));

    await expectLater(
      gateway.mix("a"),
      throwsA(isA<ResonanceException>().having((e) => e.pluginMissing, "pluginMissing", isTrue)),
    );
    expect(gateway.pluginInstalled, isFalse);
    expect(await gateway.tryStatus(), isNull);
  });

  test("a 404 with an Error body is a normal error, not a missing plugin", () async {
    final gateway = gatewayWith((request) async => jsonResponse({"Error": "That song doesn't exist."}, 404));

    await expectLater(
      gateway.mix("a"),
      throwsA(
        isA<ResonanceException>()
            .having((e) => e.pluginMissing, "pluginMissing", isFalse)
            .having((e) => e.message, "message", "That song doesn't exist."),
      ),
    );
  });

  test("409 without a message explains the song isn't analyzed", () async {
    final gateway = gatewayWith((request) async => http.Response("", 409));

    await expectLater(
      gateway.mix("a"),
      throwsA(isA<ResonanceException>().having((e) => e.message, "message", contains("analyzed"))),
    );
  });

  test("status reads the plugin and engine state", () async {
    final gateway = gatewayWith(
      (request) async => jsonResponse({
        "PluginVersion": "0.3.0.0",
        "GatewayVersion": 1,
        "EngineOnline": true,
        "Tracks": 10,
        "Analyzed": 9,
      }),
    );

    final status = await gateway.status();

    expect(status.engineOnline, isTrue);
    expect(status.gatewayVersion, 1);
    expect(status.analyzed, 9);
    expect(gateway.pluginInstalled, isTrue);
  });

  test("savePlaylist sends the name and songs in order", () async {
    late http.Request seen;
    final gateway = gatewayWith((request) async {
      seen = request;
      return jsonResponse({"Id": "p1", "Name": "Road trip", "Count": 2});
    });

    final playlist = await gateway.savePlaylist("  Road trip ", ["b", "a"]);

    expect(jsonDecode(seen.body), {
      "Name": "Road trip",
      "ItemIds": ["b", "a"],
    });
    expect(playlist.id, "p1");
    expect(playlist.count, 2);
  });

  test("field names are read case-insensitively", () {
    final song = ResonanceSong.fromJson({"id": "z", "name": "Lower", "score": 0.5});
    expect(song.id, "z");
    expect(song.name, "Lower");
    expect(song.score, 0.5);
  });
}
