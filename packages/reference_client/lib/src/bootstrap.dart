import 'dart:io';

import 'package:lexicon_sdk/lexicon_sdk.dart';

import 'native_tts_provider.dart';

/// Builds the SDK from the database files given by the
/// `KNOWLEDGE_DB` and `USER_DB` compile-time definitions. Everything is read
/// from the device, so the client works without a network (Requirement 17.4).
///
/// When the files cannot be opened the SDK is still built, with search,
/// lookup and learning unavailable, so the UI can explain why.
Future<LexiconSdk> buildReferenceSdk({
  String knowledgePath = const String.fromEnvironment('KNOWLEDGE_DB'),
  String userPath = const String.fromEnvironment('USER_DB'),
}) async {
  LexiconSdkBuilder newBuilder() => LexiconSdkBuilder()
    ..withTtsProviders(native: FlutterNativeTtsProvider());

  if (knowledgePath.isNotEmpty) {
    final opened = await newBuilder().openFiles(
      knowledgeDatabase: File(knowledgePath),
      userDatabase: userPath.isEmpty ? null : File(userPath),
    );
    if (opened case Success(:final value)) return value;
  }
  return newBuilder().build();
}
