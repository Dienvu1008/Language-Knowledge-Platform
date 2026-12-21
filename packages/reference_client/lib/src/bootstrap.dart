import 'dart:io';

import 'package:flutter/foundation.dart';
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
/// `PACK_DIR` is a directory of packs with their `catalog.json`, opened as a
/// commercial app opens the packs shipped with it (release-readiness R5);
/// the check result is kept in `PACK_STATE` (default
/// `<PACK_DIR>/bundle_state.json`, so the directory must be writable here).
/// `PACKS` lists pack files separated by `;` (for example the dictionary
/// packs and `<lang>-audio` packs). The first one set is used, then
/// `KNOWLEDGE_DB`. Recordings of audio packs are played before the device
/// voice (pm-2-audio D10).
Future<LexiconSdk> buildReferenceSdk({
  String knowledgePath = const String.fromEnvironment('KNOWLEDGE_DB'),
  String userPath = const String.fromEnvironment('USER_DB'),
  String packsList = const String.fromEnvironment('PACKS'),
  String packDir = const String.fromEnvironment('PACK_DIR'),
  String packState = const String.fromEnvironment('PACK_STATE'),
}) async {
  final clips = ClipPlayer();
  LexiconSdkBuilder newBuilder() => LexiconSdkBuilder()
    ..withTtsProviders(native: FlutterNativeTtsProvider())
    ..withAudioPlayer(clips.play);
  final userDatabase = userPath.isEmpty ? null : File(userPath);

  if (packDir.isNotEmpty) {
    final watch = Stopwatch()..start();
    final opened = await newBuilder().openBundledPacks(
      directory: Directory(packDir),
      appVersion: _appVersion,
      verificationState:
          File(packState.isEmpty ? '$packDir/bundle_state.json' : packState),
      userDatabase: userDatabase,
    );
    // Read from the device log for the device checklist
    // (docs/device-checklist.md).
    debugPrint('PACK_DIR opened in ${watch.elapsedMilliseconds} ms: '
        '${opened.isSuccess ? 'ok' : opened.errorOrNull?.message}');
    if (opened case Success(:final value)) {
      for (final p in value.packProblems) {
        debugPrint('PACK_DIR problem: ${p.packId} ${p.issue.name}');
      }
      return value;
    }
  }

  final packs = [
    for (final p in packsList.split(';'))
      if (p.trim().isNotEmpty) File(p.trim()),
  ];
  if (packs.isNotEmpty) {
    final opened =
        await newBuilder().openPacks(packs: packs, userDatabase: userDatabase);
    if (opened case Success(:final value)) return value;
  }
  if (knowledgePath.isNotEmpty) {
    final opened = await newBuilder().openFiles(
      knowledgeDatabase: File(knowledgePath),
      userDatabase: userDatabase,
    );
    if (opened case Success(:final value)) return value;
  }
  return newBuilder().build();
}

/// Packs are checked again when this changes (`APP_VERSION`).
const _appVersion =
    String.fromEnvironment('APP_VERSION', defaultValue: '0.1.0');
