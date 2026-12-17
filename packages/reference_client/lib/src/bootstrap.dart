import 'dart:io';

import 'package:lexicon_sdk/lexicon_sdk.dart';

import 'clip_player.dart';
import 'native_tts_provider.dart';

/// Builds the SDK from the database files given by the
/// `KNOWLEDGE_DB` and `USER_DB` compile-time definitions. Everything is read
/// from the device, so the client works without a network (Requirement 17.4).
///
/// When the files cannot be opened the SDK is still built, with search,
/// lookup and learning unavailable, so the UI can explain why.
///
/// `PACKS` lists pack files separated by `;` (for example the dictionary
/// packs and `<lang>-audio` packs); it is used instead of `KNOWLEDGE_DB`
/// when set. Recordings of audio packs are played before the device voice
/// (pm-2-audio D10).
Future<LexiconSdk> buildReferenceSdk({
  String knowledgePath = const String.fromEnvironment('KNOWLEDGE_DB'),
  String userPath = const String.fromEnvironment('USER_DB'),
  String packsList = const String.fromEnvironment('PACKS'),
}) async {
  final clips = ClipPlayer();
  LexiconSdkBuilder newBuilder() => LexiconSdkBuilder()
    ..withTtsProviders(native: FlutterNativeTtsProvider())
    ..withAudioPlayer(clips.play);

  final packs = [
    for (final p in packsList.split(';'))
      if (p.trim().isNotEmpty) File(p.trim()),
  ];
  if (packs.isNotEmpty) {
    final opened = await newBuilder().openPacks(
      packs: packs,
      userDatabase: userPath.isEmpty ? null : File(userPath),
    );
    if (opened case Success(:final value)) return value;
  }
  if (knowledgePath.isNotEmpty) {
    final opened = await newBuilder().openFiles(
      knowledgeDatabase: File(knowledgePath),
      userDatabase: userPath.isEmpty ? null : File(userPath),
    );
    if (opened case Success(:final value)) return value;
  }
  return newBuilder().build();
}
