import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:glados/glados.dart';
import 'package:lexicon_data/lexicon_data.dart' show KnowledgeDatabase;
import 'package:lexicon_sdk/lexicon_sdk.dart';

const _statements = [
  "INSERT INTO language VALUES ('en','English'),('vi','Vietnamese')",
  "INSERT INTO source_record (id, source_name, license_id, attribution_text, language_code, import_timestamp, dataset_version, verification_status, content_origin) VALUES ('src','Wikt','CC-BY-SA-4.0','From Wiktionary, CC BY-SA 4.0','en',1,'1','unverified','imported')",
  "INSERT INTO lexeme VALUES ('lex-run','run','run','en','verb','src')",
  "INSERT INTO word_sense VALUES ('s-run-1','lex-run','to move fast on foot','en',0,'src')",
  "INSERT INTO lexeme_fts VALUES ('lex-run','run','run')",
  "INSERT INTO lemma_trigram VALUES ('lex-run','run')",
  "INSERT INTO definition_fts VALUES ('s-run-1','to move fast on foot')",
];

enum _AiMode { none, ok, throwing, offline, badOutput }

class _Ai implements AiProviderAdapter {
  _Ai(this.mode);
  final _AiMode mode;
  @override
  String get providerName => 'fake-ai';
  @override
  bool get isCloud => true;
  @override
  Future<AiResponse> request(AiRequest request) async {
    switch (mode) {
      case _AiMode.throwing:
        throw StateError('boom');
      case _AiMode.offline:
        throw const SocketException('offline');
      case _AiMode.badOutput:
        return const AiResponse(output: {'wrong': 1}, modelId: 'm');
      default:
        return const AiResponse(output: {'text': 'hi'}, modelId: 'm');
    }
  }
}

class _Native implements NativeOsTtsProvider {
  @override
  String get name => 'native';
  @override
  bool get isCloud => false;
  @override
  bool get isEnabled => true;
  @override
  Future<bool> canSpeak(String text, LanguageCode language) async => true;
  @override
  Future<Result<void, LkpError>> speak(String text, LanguageCode language,
          {String? voiceId, double? rate}) async =>
      const Success(null);
  @override
  Future<List<Voice>> listVoices(LanguageCode language) async => [
        Voice(
            id: 'v1', name: 'V', language: language, providerName: 'native'),
      ];
}

String _sig<T>(Result<T, LkpError> r, String Function(T) f) => switch (r) {
      Success(:final value) => 'ok:${f(value)}',
      Failure(:final error) => 'err:${error.code}:${error.message}',
    };

void main() {
  final en = LanguageCode('en');
  late Directory dir;
  final sdks = <_AiMode, LexiconSdk>{};
  const schema = <String, Object?>{
    'type': 'object',
    'required': ['text'],
  };
  const aiReq = AiRequest(task: 't', text: 'x');

  setUpAll(() async {
    // Several SDKs (one per AI mode) are open at once, each on its own files.
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    dir = await Directory.systemTemp.createTemp('ai_iso');
    final kFile = File('${dir.path}/knowledge.db');
    final db = KnowledgeDatabase(NativeDatabase(kFile));
    for (final s in _statements) {
      await db.customStatement(s);
    }
    await db.close();
    for (final mode in _AiMode.values) {
      final b = LexiconSdkBuilder()
          .withTtsProviders(native: _Native());
      if (mode != _AiMode.none) b.withAiProvider(_Ai(mode));
      final r = await b.openFiles(
          knowledgeDatabase: kFile,
          userDatabase: File('${dir.path}/user_${mode.name}.db'));
      final sdk = r.valueOrNull!;
      if (mode != _AiMode.none) await sdk.grantConsent('fake-ai');
      sdks[mode] = sdk;
    }
  });

  tearDownAll(() async {
    for (final s in sdks.values) {
      await s.close();
    }
    try {
      await dir.delete(recursive: true);
    } catch (_) {}
  });

  /// Non-AI behavior of one SDK for the given inputs, as comparable text.
  Future<List<String>> nonAi(LexiconSdk sdk, String text, bool save) async {
    final out = <String>[];
    out.add(_sig(await sdk.search(text),
        (l) => l.map((e) => '$e|${e.score}|${e.gloss}').join(',')));
    out.add(_sig(await sdk.autocomplete(text), (l) => l.join(',')));
    final sentence = 'I run $text daily';
    final tokens = await sdk.tokenize(sentence, en);
    out.add(_sig(tokens, (l) => l.map((t) => t.text).join(',')));
    for (final t in tokens.valueOrNull ?? const <Token>[]) {
      final ctx = LookupContext(
          token: t,
          surroundingText: sentence,
          sourceLanguage: en,
          kind: LookupContextKind.example);
      out.add(_sig(
          await sdk.lookupToken(t, sentence, en, ctx),
          (r) => r.candidates
              .map((c) =>
                  '${c.lexeme.id}:${c.senses.map((s) => s.id).join('/')}:${c.relevance}')
              .join(',')));
    }
    out.add(_sig(await sdk.speak(text, en), (r) => r.toString()));
    out.add(_sig(await sdk.listVoices(en), (v) => v.length.toString()));
    if (save) {
      out.add(_sig(await sdk.learning.saveWordSense(StableId('s-run-1')),
          (i) => '${i.wordSenseId}'));
    }
    out.add(_sig(
        await sdk.learning.listSavedItems(),
        (l) => l
            .map((i) =>
                '${i.wordSenseId}|${i.headwordSnapshot}|${i.definitionSnapshot}|${i.isOrphaned}')
            .join(',')));
    for (final c in [
      SdkCapability.search,
      SdkCapability.lookup,
      SdkCapability.learning,
      SdkCapability.tts
    ]) {
      out.add('$c=${sdk.capability(c)}');
    }
    return out;
  }

  // Feature: language-knowledge-platform, Property 42: AI unavailability leaves other capabilities unaffected
  // **Validates: Requirements 14.1, 14.8**
  Glados2(any.letters, any.bool, ExploreConfig(numRuns: 100)).test(
      'non-AI capabilities are identical whatever the AI state', (text, save) async {
    final baseline = await nonAi(sdks[_AiMode.none]!, text, save);
    for (final mode in _AiMode.values) {
      final sdk = sdks[mode]!;
      // AI call first, so any leakage into other capabilities would show.
      final ai = await sdk.generateAi(aiReq, outputSchema: schema);
      switch (mode) {
        case _AiMode.none:
          expect(ai.errorOrNull, isA<CapabilityUnavailableError>());
          expect(sdk.capability(SdkCapability.ai), CapabilityStatus.unavailable);
        case _AiMode.ok:
          expect(ai.isSuccess, isTrue);
        case _AiMode.throwing:
        case _AiMode.offline:
          expect(ai.errorOrNull, isA<ProviderUnavailableError>());
        case _AiMode.badOutput:
          expect(ai.errorOrNull, isA<LkpError>());
          expect(ai.isFailure, isTrue);
      }
      // save only once per run is fine: saveWordSense is repeated identically
      // across SDKs, so the compared output stays equal.
      final other = mode == _AiMode.none
          ? baseline
          : await nonAi(sdk, text, save);
      expect(other, baseline, reason: 'mode $mode');
    }
  });
}
