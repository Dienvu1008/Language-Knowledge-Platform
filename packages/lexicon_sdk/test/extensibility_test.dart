// Extensibility tests (Requirements 20.1, 20.2, 20.3, 20.5): a second language
// is added with data only, a custom LanguageStrategy is optional, and stub
// TTS/ASR/AI providers plug in through existing interfaces.
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:lexicon_data/lexicon_data.dart' show KnowledgeDatabase;
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:test/test.dart';

const _statements = [
  "INSERT INTO language VALUES ('en','English'),('fr','French'),('de','German')",
  "INSERT INTO source_record (id, source_name, license_id, attribution_text, language_code, import_timestamp, dataset_version, verification_status, content_origin) VALUES ('src','Fixture','CC0-1.0','Fixture data, CC0','fr',1,'1','unverified','imported')",
  // French and German entries: data only, no code for these languages.
  "INSERT INTO lexeme VALUES ('lex-chat','chat','chat','fr','noun','src')",
  "INSERT INTO word_sense VALUES ('s-chat','lex-chat','a small domesticated feline','en',0,'src')",
  "INSERT INTO lexeme_fts VALUES ('lex-chat','chat','chat')",
  "INSERT INTO lemma_trigram VALUES ('lex-chat','chat')",
  "INSERT INTO definition_fts VALUES ('s-chat','a small domesticated feline')",
  "INSERT INTO lexeme VALUES ('lex-strasse','strasse','strasse','de','noun','src')",
  "INSERT INTO word_sense VALUES ('s-strasse','lex-strasse','a road in a town','en',0,'src')",
  "INSERT INTO lexeme_fts VALUES ('lex-strasse','strasse','strasse')",
  "INSERT INTO lemma_trigram VALUES ('lex-strasse','strasse')",
  "INSERT INTO definition_fts VALUES ('s-strasse','a road in a town')",
];

Future<void> _buildKnowledgeFile(File file) async {
  final db = KnowledgeDatabase(NativeDatabase(file));
  for (final s in _statements) {
    await db.customStatement(s);
  }
  await db.close();
}

/// German strategy that maps the eszett to "ss" (a custom per-language rule).
class _GermanStrategy implements LanguageStrategy {
  const _GermanStrategy();
  static const _fallback = DefaultUnicodeStrategy();

  @override
  List<TextSpanToken> tokenize(String text) => _fallback.tokenize(text);

  @override
  String normalize(String text) =>
      _fallback.normalize(text).replaceAll('ß', 'ss');
}

class _StubTts implements TtsProvider {
  final List<String> spoken = [];
  @override
  String get name => 'stub-tts';
  @override
  bool get isCloud => false;
  @override
  bool get isEnabled => true;
  @override
  Future<bool> canSpeak(String text, LanguageCode language) async => true;
  @override
  Future<Result<void, LkpError>> speak(String text, LanguageCode language,
      {String? voiceId, double? rate}) async {
    spoken.add('${language.tag}:$text');
    return const Success(null);
  }

  @override
  Future<List<Voice>> listVoices(LanguageCode language) async => [
        Voice(id: 'v', name: 'V', language: language, providerName: name)
      ];
}

class _StubNativeTts extends _StubTts implements NativeOsTtsProvider {
  @override
  String get name => 'stub-native';
}

class _StubAsr implements AsrService {
  LanguageCode? selected;
  @override
  Future<Set<LanguageCode>> supportedLanguages() async =>
      {LanguageCode('fr'), LanguageCode('de')};
  @override
  Future<Result<void, LkpError>> selectLanguage(LanguageCode language) async {
    selected = language;
    return const Success(null);
  }

  @override
  Future<Result<void, LkpError>> startMicrophoneInput() async =>
      const Success(null);
  @override
  Future<void> stopMicrophoneInput() async {}
  @override
  Future<Result<TranscriptionResult, LkpError>> recognizeWord() async =>
      Success(TranscriptionResult(text: 'chat', languageCode: selected!));
  @override
  Future<Result<TranscriptionResult, LkpError>> transcribeSentence() async =>
      Success(TranscriptionResult(text: 'le chat', languageCode: selected!));
}

class _StubAi implements AiProviderAdapter {
  @override
  String get providerName => 'stub-ai';
  @override
  bool get isCloud => false;
  @override
  Future<AiResponse> request(AiRequest request) async => const AiResponse(
      output: {'explanation': 'stub'}, modelId: 'stub-model-1');
}

void main() {
  late Directory dir;
  final fr = LanguageCode('fr');
  final de = LanguageCode('de');

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('sdk_extensibility');
    await _buildKnowledgeFile(File('${dir.path}/knowledge.db'));
  });
  tearDown(() async {
    try {
      dir.deleteSync(recursive: true);
    } catch (_) {}
  });

  Future<LexiconSdk> open(LexiconSdkBuilder builder) async {
    final opened = await builder.openFiles(
        knowledgeDatabase: File('${dir.path}/knowledge.db'),
        userDatabase: File('${dir.path}/user.db'));
    expect(opened.isSuccess, isTrue, reason: '${opened.errorOrNull}');
    final sdk = opened.valueOrNull!;
    addTearDown(sdk.close);
    return sdk;
  }

  LookupContext ctxFor(Token t, String text, LanguageCode lang) => LookupContext(
      token: t,
      surroundingText: text,
      sourceLanguage: lang,
      kind: LookupContextKind.example);

  group('second language via data only (20.1)', () {
    test('search, lookup and save work for fr and de with no new code',
        () async {
      final sdk = await open(LexiconSdkBuilder());

      final found = await sdk.search('chat', sourceLanguage: fr);
      expect(found.valueOrNull!.first.headword, 'chat');
      expect(found.valueOrNull!.first.languageCode, fr);
      expect((await sdk.search('chat', sourceLanguage: de)).valueOrNull,
          isEmpty);

      // Lookup runs on the default strategy: none is registered for fr.
      final token = (await sdk.tokenize('un chat noir', fr))
          .valueOrNull!
          .firstWhere((t) => t.text == 'chat');
      final look = await sdk.lookupToken(
          token, 'un chat noir', fr, ctxFor(token, 'un chat noir', fr));
      expect(look.valueOrNull!.candidates.single.lexeme.lemma, 'chat');
      expect(look.valueOrNull!.candidates.single.lexeme.languageCode, fr);

      // Save and list.
      expect((await sdk.learning.saveWordSense(StableId('s-chat'))).isSuccess,
          isTrue);
      final saved = (await sdk.learning.listSavedItems()).valueOrNull!;
      expect(saved.single.headwordSnapshot, 'chat');
    });
  });

  group('LanguageStrategy extension (20.2, 20.3)', () {
    test('registry falls back to the default strategy when none is registered',
        () {
      final registry = LanguageStrategyRegistry();
      expect(registry.isRegistered(de), isFalse);
      expect(registry.forLanguage(de), isA<DefaultUnicodeStrategy>());

      registry.register(de, const _GermanStrategy());
      expect(registry.isRegistered(de), isTrue);
      expect(registry.forLanguage(de), isA<_GermanStrategy>());
      // Other languages are unaffected.
      expect(registry.forLanguage(fr), isA<DefaultUnicodeStrategy>());
    });

    test('a custom strategy changes lookup for its language only', () async {
      const text = 'Die STRAßE ist lang';

      // Default fallback: "straße" does not match the stored lemma "strasse".
      final plain = await open(LexiconSdkBuilder());
      var token = (await plain.tokenize(text, de))
          .valueOrNull!
          .firstWhere((t) => t.text == 'STRAßE');
      var look = await plain.lookupToken(token, text, de, ctxFor(token, text, de));
      expect(look.valueOrNull!.isNotFound, isTrue);
      await plain.close();
      File('${dir.path}/user.db').deleteSync();

      // Custom strategy registered for de resolves it.
      final registry = LanguageStrategyRegistry()
        ..register(de, const _GermanStrategy());
      final custom =
          await open(LexiconSdkBuilder().withLanguageStrategies(registry));
      token = (await custom.tokenize(text, de))
          .valueOrNull!
          .firstWhere((t) => t.text == 'STRAßE');
      look = await custom.lookupToken(token, text, de, ctxFor(token, text, de));
      expect(look.valueOrNull!.candidates.single.lexeme.lemma, 'strasse');
    });
  });

  group('stub providers plug in without interface changes (20.5)', () {
    test('TTS, ASR and AI stubs register and leave search/lookup/learning alone',
        () async {
      final tts = _StubTts();
      final asr = _StubAsr();
      final sdk = await open(LexiconSdkBuilder()
          .withTtsProviders(
              native: _StubNativeTts(), optionalProviders: [tts])
          .withAsr(asr)
          .withAiProvider(_StubAi()));

      expect(sdk.capability(SdkCapability.tts), CapabilityStatus.available);
      expect(sdk.capability(SdkCapability.asr), CapabilityStatus.available);
      expect(sdk.capability(SdkCapability.ai), CapabilityStatus.available);

      final spoken = await sdk.speak('chat', fr);
      expect(spoken.valueOrNull!.source, TtsSource.optionalProvider);
      expect(tts.spoken, ['fr:chat']);

      expect((await sdk.selectAsrLanguage(fr)).isSuccess, isTrue);
      expect((await sdk.recognizeWord()).valueOrNull!.text, 'chat');

      final ai = await sdk.generateAi(const AiRequest(task: 't', text: 'chat'),
          outputSchema: <String, Object?>{'type': 'object'});
      final content = ai.valueOrNull!;
      expect(content.providerName, 'stub-ai');
      expect(content.verificationStatus, VerificationStatus.unverified);
      expect(content.contentOrigin, ContentOrigin.aiGenerated);

      // Lookup_Engine and Learning_Engine behave as before.
      expect((await sdk.search('chat')).valueOrNull, isNotEmpty);
      expect((await sdk.learning.saveWordSense(StableId('s-chat'))).isSuccess,
          isTrue);
    });

    test('a pronunciation assessor stays optional', () async {
      final sdk = await open(LexiconSdkBuilder());
      final r = await sdk.assessPronunciation(
          audio: Uint8List(0), referenceText: 'chat', languageCode: fr);
      expect(r.errorOrNull, isA<CapabilityUnavailableError>());
    });
  });
}
