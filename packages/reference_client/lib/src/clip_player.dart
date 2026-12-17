import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';

/// Plays the recordings of audio packs (pm-2-audio D10). The SDK gives the
/// MP3 bytes; they are written once to a temporary file and played from
/// there, which works on every platform `audioplayers` supports.
final class ClipPlayer {
  ClipPlayer({AudioPlayer? player}) : _player = player ?? AudioPlayer();

  final AudioPlayer _player;

  Future<void> play(AudioClip clip) async {
    final dir = Directory('${Directory.systemTemp.path}/lkp_audio')
      ..createSync(recursive: true);
    final name = clip.mediaAssetId.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final file = File('${dir.path}/$name.mp3');
    if (!file.existsSync() || file.lengthSync() != clip.bytes.length) {
      file.writeAsBytesSync(clip.bytes, flush: true);
    }
    await _player.stop();
    await _player.play(DeviceFileSource(file.path, mimeType: clip.mimeType));
  }

  Future<void> dispose() => _player.dispose();
}
