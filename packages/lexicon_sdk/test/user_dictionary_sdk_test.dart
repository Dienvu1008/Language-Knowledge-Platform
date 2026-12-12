// User dictionary through the SDK (user-dictionary tasks 6.1 to 6.3).
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:lexicon_sdk/testing.dart';
import 'package:test/test.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory tmp;
  late Map<String, File> packs;
  final en = LanguageCode('en');

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('sdk_user_dict_');
    final release = File('${tmp.path}/full.sqlite');
    final tiers = await writeSampleRelease(release);
    final split = await splitRelease(SplitConfig(
      release: release,
      outputDirectory: Directory('${tmp.path}/packs'),
      version: '2026.12.12',
      tierAssignment: tiers,
    ));
    packs = {for (final p in split.packs) p.info.packId: p.file};
  });
  tearDownAll(() => tmp.deleteSync(recursive: true));

  var n = 0;
  Future<LexiconSdk> open({bool user = true, List<String>? ids}) async {
    final r = await LexiconSdkBuilder().openPacks(
        packs: [for (final id in ids ?? packs.keys) packs[id]!],
        userDatabase: user ? File('${tmp.path}/user${n++}.sqlite') : null);
    final sdk = r.valueOrNull!;
    addTearDown(sdk.close);
    return sdk;
  }

  Future<List<String>> tokens(LexiconSdk sdk, String text) async =>
      [for (final t in (await sdk.tokenize(text, en)).valueOrNull!) t.text];

  LookupContext ctx(Token t, String text) => LookupContext(
      token: t,
      surroundingText: text,
      sourceLanguage: en,
      kind: LookupContextKind.example);

  test('unavailable without a User_Database', () async {
    final sdk = await open(user: false);
    expect(sdk.capability(SdkCapability.userDictionary),
        CapabilityStatus.unavailable);
    final r = await sdk.userDictionary
        .createEntry(lemma: 'x', languageCode: 'en', partOfSpeech: 'noun');
    expect(r.errorOrNull, isA<CapabilityUnavailableError>());
  });

  test('an entry is read, searched, looked up and attributed', () async {
    final sdk = await open();
    expect(sdk.capability(SdkCapability.userDictionary),
        CapabilityStatus.available);
    final d = sdk.userDictionary;
    final e = (await d.createEntry(
            lemma: 'skibidi', languageCode: 'en', partOfSpeech: 'adj'))
        .valueOrNull!;
    final s = (await d.addSense(e.id,
            definition: 'silly', definitionLanguageCode: 'en'))
        .valueOrNull!;
    await d.addTranslation(s.id, text: 'ngớ ngẩn', targetLanguageCode: 'vi');

    expect((await sdk.knowledge.getLexeme(e.id)).valueOrNull!.lemma, 'skibidi');
    expect((await sdk.knowledge.getSenses(e.id)).valueOrNull!.single.id, s.id);
    expect(
        (await sdk.knowledge.getTranslationsOfSense(s.id))
            .valueOrNull!
            .single
            .targetText,
        'ngớ ngẩn');

    final hits = (await sdk.search('skibidi')).valueOrNull!;
    expect(hits.first.stableId, e.id);
    expect((await sdk.autocomplete('skib')).valueOrNull, contains('skibidi'));

    const text = 'That is so skibidi';
    final token = (await sdk.tokenize(text, en))
        .valueOrNull!
        .firstWhere((t) => t.text == 'skibidi');
    final look =
        (await sdk.lookupToken(token, text, en, ctx(token, text))).valueOrNull!;
    expect(look.candidates.single.lexeme.id, e.id);
    expect(look.candidates.single.senses.single.id, s.id);

    final credit = (await sdk.attributionForLexeme(e)).valueOrNull!;
    expect(credit.contentOrigin, ContentOrigin.userCreated);
  });

  test('my meaning of a dataset word follows its own senses', () async {
    final sdk = await open();
    final house = StableId(Sample.houseLexeme);
    final s = (await sdk.userDictionary.addSense(house,
            definition: 'where my family lives', definitionLanguageCode: 'en'))
        .valueOrNull!;
    final senses = (await sdk.knowledge.getSenses(house)).valueOrNull!;
    expect(senses.last.id, s.id);
    expect(senses.first.id.value, Sample.houseSense);
    // Search for my definition finds the dataset headword.
    final hits = (await sdk.search('family')).valueOrNull!;
    expect(hits.any((h) => h.stableId == s.id && h.headword == 'house'), isTrue);
  });

  test('a multiword entry is one token right after it is created', () async {
    final sdk = await open();
    expect(await tokens(sdk, 'we touch grass today'),
        ['we', 'touch', 'grass', 'today']);
    final e = (await sdk.userDictionary.createEntry(
            lemma: 'touch grass', languageCode: 'en', partOfSpeech: 'verb'))
        .valueOrNull!;
    expect(await tokens(sdk, 'we touch grass today'),
        ['we', 'touch grass', 'today']);
    // Dataset multiword headwords still work.
    expect(await tokens(sdk, 'I look up the house'),
        ['I', 'look up', 'the', 'house']);
    await sdk.userDictionary.deleteEntry(e.id);
    expect(await tokens(sdk, 'we touch grass today'),
        ['we', 'touch', 'grass', 'today']);
  });

  test('a saved user sense is studied and orphaned when deleted', () async {
    final sdk = await open();
    final d = sdk.userDictionary;
    final e = (await d.createEntry(
            lemma: 'rizz', languageCode: 'en', partOfSpeech: 'noun'))
        .valueOrNull!;
    final s = (await d.addSense(e.id,
            definition: 'charm', definitionLanguageCode: 'en'))
        .valueOrNull!;
    final item = (await sdk.learning.saveWordSense(s.id)).valueOrNull!;
    expect(item.headwordSnapshot, 'rizz');
    final card = await sdk.learning.enableFlashcard(item.id);
    expect(card.isSuccess, isTrue);
    await d.deleteEntry(e.id);
    final after = (await sdk.learning.getSavedItem(item.id)).valueOrNull!;
    expect(after.isOrphaned, isTrue);
    expect(after.definitionSnapshot, 'charm');
    expect((await sdk.learning.getFlashcard(item.id)).isSuccess, isTrue);
  });

  test('user content survives removing and reopening packs', () async {
    final file = File('${tmp.path}/keep.sqlite');
    var r = await LexiconSdkBuilder().openPacks(
        packs: [for (final p in packs.values) p], userDatabase: file);
    var sdk = r.valueOrNull!;
    final s = (await sdk.userDictionary.addSense(StableId(Sample.houseLexeme),
            definition: 'home', definitionLanguageCode: 'en'))
        .valueOrNull!;
    await sdk.close();
    // Without the pack of "house" the sense stays readable with its host.
    r = await LexiconSdkBuilder().openPacks(
        packs: [packs['vi-full']!], userDatabase: file);
    sdk = r.valueOrNull!;
    addTearDown(sdk.close);
    expect((await sdk.knowledge.getWordSense(s.id)).valueOrNull!.definitionText,
        'home');
    expect((await sdk.userDictionary.hostOf(s.id)).valueOrNull!.headword,
        'house');
  });
}
