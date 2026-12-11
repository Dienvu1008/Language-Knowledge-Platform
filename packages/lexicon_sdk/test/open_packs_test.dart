// Language packs task 4.2: the SDK over a Pack_Set (Requirements 4.1, 4.4,
// 4.5, 6.2).
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:lexicon_data/pack_testing.dart';
import 'package:lexicon_data/pack_tools.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:test/test.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory tmp;
  late File release;
  late Map<String, File> packs;
  final en = LanguageCode('en');
  final vi = LanguageCode('vi');

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('sdk_packs_');
    release = File('${tmp.path}/full.sqlite');
    final tiers = await writeSampleRelease(release);
    final split = await splitRelease(SplitConfig(
      release: release,
      outputDirectory: Directory('${tmp.path}/packs'),
      version: '2026.12.11',
      tierAssignment: tiers,
    ));
    packs = {for (final p in split.packs) p.info.packId: p.file};
  });
  tearDownAll(() => tmp.deleteSync(recursive: true));

  Future<LexiconSdk> open(List<String> ids) async {
    final r = await LexiconSdkBuilder()
        .openPacks(packs: [for (final id in ids) packs[id]!]);
    final sdk = r.valueOrNull!;
    addTearDown(sdk.close);
    return sdk;
  }

  Future<List<String>> tokens(
          LexiconSdk sdk, String text, LanguageCode l) async =>
      [for (final t in (await sdk.tokenize(text, l)).valueOrNull!) t.text];

  test('two languages: search, lookup, examples, translations, attribution',
      () async {
    final sdk = await open(['vi-full', 'en-ext', 'en-core']);
    expect(sdk.packs.map((p) => p.packId), ['en-core', 'en-ext', 'vi-full']);
    expect(sdk.installedLanguages, {en, vi});

    // Search spans the packs and keeps the exact match first.
    final hits = (await sdk.search('house')).valueOrNull!;
    expect(hits.first.matchKind, MatchKind.exact);
    expect(hits.first.lexemeId.value, Sample.houseLexeme);
    final nha = (await sdk.search('nha', sourceLanguage: vi)).valueOrNull!;
    expect(nha.first.lexemeId.value, Sample.nhaLexeme);

    // "look up" (en-ext) is one token for the English tokenizer.
    expect(await tokens(sdk, 'I look up the house', en),
        ['I', 'look up', 'the', 'house']);

    final examples = (await sdk.knowledge
            .getExamplesOfLexeme(StableId(Sample.houseLexeme)))
        .valueOrNull!;
    expect(examples.single.id.value, Sample.enSentence);
    final translations = (await sdk.knowledge
            .getTranslationsOfExample(StableId(Sample.enSentence)))
        .valueOrNull!;
    expect(translations.single.text, 'Tôi nhìn ngôi nhà.');
    expect(translations.single.languageCode, vi);
    final credit = await sdk
        .attributionForSourceRecord(translations.single.sourceRecordId);
    expect(credit.isSuccess, isTrue);

    final senseTr = (await sdk.knowledge
            .getTranslationsOfSense(StableId(Sample.houseSense)))
        .valueOrNull!;
    expect(senseTr.single.targetText, 'nhà');
  });

  test('without the target pack the sentence translation is hidden',
      () async {
    final sdk = await open(['en-core', 'en-ext']);
    expect(sdk.installedLanguages, {en});
    expect(
        (await sdk.knowledge
                .getTranslationsOfExample(StableId(Sample.enSentence)))
            .valueOrNull,
        isEmpty);
    expect((await sdk.knowledge.getLexeme(StableId(Sample.nhaLexeme)))
        .errorOrNull, isA<NotFoundError>());
    // The gloss translation is text, so it stays visible (decision D4).
    expect(
        (await sdk.knowledge
                .getTranslationsOfSense(StableId(Sample.houseSense)))
            .valueOrNull!
            .single
            .targetLanguageCode,
        vi);
  });

  test('a missing dependency is a DatabaseOpenError', () async {
    final r = await LexiconSdkBuilder().openPacks(packs: [packs['en-ext']!]);
    expect(r.errorOrNull, isA<DatabaseOpenError>());
    expect((await LexiconSdkBuilder().openPacks(packs: const [])).errorOrNull,
        isA<DatabaseOpenError>());
  });

  test('openFiles on the unsplit release is one legacy pack', () async {
    final sdk = (await LexiconSdkBuilder().openFiles(knowledgeDatabase: release))
        .valueOrNull!;
    addTearDown(sdk.close);
    expect(sdk.packs.single.isLegacy, isTrue);
    expect(sdk.installedLanguages, {en, vi});
    expect((await sdk.search('house')).valueOrNull!.first.lexemeId.value,
        Sample.houseLexeme);
  });
}
