// Which songs the phone can't play as they are, so Jellyfin has to convert
// them while streaming. Jellyfin libraries often hold formats like WMA that
// Android's and Apple's players don't support, and playing those directly
// fails with "Source error".

import 'dart:io' show Platform;

import 'package:resonance/models/jellyfin_models.dart';

/// Containers and codecs that neither phone platform plays natively.
const _unplayableEverywhere = {
  'asf', 'wma', 'wmav1', 'wmav2', 'wmapro', 'wmalossless', // Windows Media
  'ape', // Monkey's Audio
  'wv', 'wavpack',
  'dsf', 'dff', 'dsd', 'dsd_lsbf', 'dsd_msbf', 'dsd_lsbf_planar', 'dsd_msbf_planar',
  'mpc', 'musepack', 'mpc7', 'mpc8',
  'tta', 'tak',
  'ra', 'rm', 'cook', 'realaudio',
  'mka', 'ac4',
};

/// Extra ones Apple's player can't open (it has no Ogg support).
const _unplayableOnIos = {'ogg', 'oga', 'vorbis', 'opus', 'webm'};

/// True if [item] has to be converted by Jellyfin to play on this phone.
/// [isIos] is only for tests.
bool needsTranscodeForDevice(BaseItemDto item, {bool? isIos}) {
  final ios = isIos ?? Platform.isIOS;
  final names = <String>{};
  void add(String? value) {
    if (value == null) return;
    for (final part in value.toLowerCase().split(',')) {
      final trimmed = part.trim();
      if (trimmed.isNotEmpty) names.add(trimmed);
    }
  }

  add(item.container);
  final path = item.path;
  if (path != null && path.contains('.')) add(path.substring(path.lastIndexOf('.') + 1));
  for (final source in item.mediaSources ?? const <MediaSourceInfo>[]) {
    add(source.container);
    for (final stream in source.mediaStreams) {
      if (stream.type == 'Audio') add(stream.codec);
    }
  }

  return names.any((n) => _unplayableEverywhere.contains(n) || (ios && _unplayableOnIos.contains(n)));
}
