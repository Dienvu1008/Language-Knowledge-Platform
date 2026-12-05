import 'dart:io';

import 'package:drift/native.dart';
import 'package:lexicon_data/lexicon_data.dart' show KnowledgeDatabase;
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:test/test.dart';

const _statements = [
  "INSERT INTO language VALUES ('en','English'),('vi','Vietnamese')",
  "INSERT INTO source_record (id, source_name, license_id, attribution_text, language_code, import_timestamp, dataset_version, verification_status, content_origin) VALUES ('src','Wikt','CC-BY-SA-4.0','From Wiktionary, CC BY-SA 4.0','en',1,'1','unverified','imported')",
  "INSERT INTO lexeme VALUES ('lex-run','run','run','en','verb','src')",
  "INSERT INTO word_sense VALUES ('s-run-1','lex-run','to move fast on foot','en',0,'src')",
  "INSERT INTO lexeme_fts VALUES ('lex-run','run','run')",
  "INSERT INTO lemma_trigram VALUES ('lex-run','run')",
  "INSERT INTO definition_fts VALUES ('s-run-1','to move fast on foot')",
];

Future<void> _buildKnowledgeFile(File file) async {
  final db = KnowledgeDatabase(NativeDatabase(file));
  for (final s in _statements) {
    await db.customStatement(s);
  }
  await db.close();
}

class _FakeAi implements AiProviderAdapter {
  @override
  String get providerName => 'fake-ai';
  @override
  bool get isCloud => true;
  @override
  Future<AiResponse> request(AiRequest request) async =>
      const AiResponse(output: {'text': 'hi'}, modelId: 'm1');
}

void main() {
  late Directory dir;
  late File kFile;
  late File uFile;
  final en = LanguageCode('en');

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('sdk_test');
    kFile = File('${dir.path}/knowledge.db');
    uFile = File('${dir.path}/user.db');
    await _buildKnowledgeFile(kFile);
  });

  tearDown(() async {
    try {
      await dir.delete(recursive: true);
    } catch (_) {}
  });

  Future<LexiconSdk> open({bool user = true}) async {
    final r = await LexiconSdkBuilder()
        .openFiles(knowledgeDatabase: kFile, userDatabase: user ? uFile : null);
    expect(r.isSuccess, isTrue, reason: '${r.errorOrNull}');
    return r.valueOrNull!;
  }

  test('search, lookup and learning work over file databases', () async {
    final sdk = await open();
    addTearDown(sdk.close);

    final found = await sdk.search('run');
    expect(found.valueOrNull!.first.headword, 'run');

    final tokens = sdk.tokenize('I run daily', en);
    final token =
        (await tokens).valueOrNull!.firstWhere((t) => t.text == 'run');
    final ctx = LookupContext(
        token: token,
        surroundingText: 'I run daily',
        sourceLanguage: en,
        kind: LookupContextKind.example);
    final look = await sdk.lookupToken(token, 'I run daily', en, ctx);
    expect(look.valueOrNull!.candidates.single.lexeme.lemma, 'run');

    final saved = await sdk.learning.saveWordSense(StableId('s-run-1'));
    expect(saved.isSuccess, isTrue);
    final items = await sdk.learning.listSavedItems();
    expect(items.valueOrNull, hasLength(1));
    final missing = await sdk.learning.saveWordSense(StableId('nope'));
    expect(missing.errorOrNull, isA<NotFoundError>());

    expect((await sdk.knowledge.getLexeme(StableId('lex-run'))).isSuccess,
        isTrue);
    expect((await sdk.knowledge.getLexeme(StableId('x'))).errorOrNull,
        isA<NotFoundError>());
  });

  test('registered capabilities are available; unregistered are not',
      () async {
    final sdk = await open();
    addTearDown(sdk.close);
    for (final c in [
      SdkCapability.search,
      SdkCapability.lookup,
      SdkCapability.learning
    ]) {
      expect(sdk.capability(c), CapabilityStatus.available, reason: '$c');
    }
    for (final c in [
      SdkCapability.tts,
      SdkCapability.asr,
      SdkCapability.pronunciation,
      SdkCapability.ai
    ]) {
      expect(sdk.capability(c), CapabilityStatus.unavailable, reason: '$c');
    }
  });

  test('unavailable capabilities return CapabilityUnavailableError', () async {
    final sdk = await open();
    addTearDown(sdk.close);
    final speak = await sdk.speak('hi', en);
    expect(speak.errorOrNull, isA<CapabilityUnavailableError>());
    final ai = await sdk.generateAi(const AiRequest(task: 't', text: 'x'),
        outputSchema: <String, Object?>{'type': 'object'});
    expect(ai.errorOrNull, isA<CapabilityUnavailableError>());
    expect(
        (ai.errorOrNull as CapabilityUnavailableError).capability, 'ai');
    expect((await sdk.recognizeWord()).errorOrNull,
        isA<CapabilityUnavailableError>());
    // Other capabilities keep working.
    expect((await sdk.search('run')).isSuccess, isTrue);
  });

  test('learning is unavailable without a User_Database', () async {
    final sdk = await open(user: false);
    addTearDown(sdk.close);
    expect(sdk.capability(SdkCapability.learning), CapabilityStatus.unavailable);
    expect((await sdk.learning.listSavedItems()).errorOrNull,
        isA<CapabilityUnavailableError>());
    expect((await sdk.search('run')).isSuccess, isTrue);
  });

  test('missing knowledge file yields DatabaseOpenError, not an exception',
      () async {
    final r = await LexiconSdkBuilder()
        .openFiles(knowledgeDatabase: File('${dir.path}/none.db'));
    expect(r.errorOrNull, isA<DatabaseOpenError>());
  });

  test('exposes record attribution and distinct AI attribution', () async {
    final sdk = await open();
    addTearDown(sdk.close);

    final lexeme =
        (await sdk.knowledge.getLexeme(StableId('lex-run'))).valueOrNull!;
    final attr = (await sdk.attributionForLexeme(lexeme)).valueOrNull!;
    expect(attr.text, 'From Wiktionary, CC BY-SA 4.0');
    expect(attr.licenseId, 'CC-BY-SA-4.0');
    expect(attr.contentOrigin, ContentOrigin.imported);

    final unknown = await sdk.attributionForSourceRecord(StableId('zzz'));
    expect(unknown.errorOrNull, isA<NotFoundError>());

    final content = AiContent(
        content: const {'text': 'hi'},
        providerName: 'fake-ai',
        modelId: 'm1',
        timestamp: DateTime.utc(2025, 1, 1));
    final aiAttr = sdk.aiAttribution(content);
    expect(aiAttr, isA<AiAttribution>());
    expect(aiAttr, isNot(isA<RecordAttribution>()));
    expect(aiAttr.text, contains('AI-generated'));
    expect(aiAttr.verificationStatus, VerificationStatus.unverified);
    expect(aiAttr.contentOrigin, ContentOrigin.aiGenerated);
  });

  test('AI provider is gated by consent adapted from the consent store',
      () async {
    final r = await LexiconSdkBuilder()
        .withAiProvider(_FakeAi())
        .openFiles(knowledgeDatabase: kFile, userDatabase: uFile);
    final sdk = r.valueOrNull!;
    addTearDown(sdk.close);
    expect(sdk.capability(SdkCapability.ai), CapabilityStatus.available);

    const JsonSchema schema = {'type': 'object'};
    const req = AiRequest(task: 't', text: 'secret');
    final denied = await sdk.generateAi(req, outputSchema: schema);
    expect(denied.errorOrNull, isA<ConsentRequiredError>());

    await sdk.grantConsent('fake-ai');
    final ok = await sdk.generateAi(req, outputSchema: schema);
    expect(ok.valueOrNull!.providerName, 'fake-ai');
    expect(sdk.aiAttribution(ok.valueOrNull!).modelId, 'm1');
  });
}


