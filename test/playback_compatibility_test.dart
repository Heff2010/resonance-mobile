import 'package:flutter_test/flutter_test.dart';
import 'package:resonance/models/jellyfin_models.dart';
import 'package:resonance/services/playback_compatibility.dart';

BaseItemDto song({String? container, String? path}) =>
    BaseItemDto(id: const BaseItemId('x'), container: container, path: path);

void main() {
  test('WMA is converted on both platforms', () {
    final wma = song(container: 'asf', path: '/music/Feeling This.wma');
    expect(needsTranscodeForDevice(wma, isIos: false), isTrue);
    expect(needsTranscodeForDevice(wma, isIos: true), isTrue);
  });

  test('common formats play as they are', () {
    for (final c in ['flac', 'mp3', 'm4a', 'aac', 'wav']) {
      expect(needsTranscodeForDevice(song(container: c), isIos: false), isFalse, reason: c);
      expect(needsTranscodeForDevice(song(container: c), isIos: true), isFalse, reason: c);
    }
  });

  test('Ogg plays on Android but is converted on iPhone', () {
    final ogg = song(container: 'ogg', path: '/music/a.ogg');
    expect(needsTranscodeForDevice(ogg, isIos: false), isFalse);
    expect(needsTranscodeForDevice(ogg, isIos: true), isTrue);
  });

  test('the file extension is enough when the container is missing', () {
    expect(needsTranscodeForDevice(song(path: '/music/x.APE'), isIos: false), isTrue);
  });

  test('no information means play as is', () {
    expect(needsTranscodeForDevice(song(), isIos: false), isFalse);
  });
}
