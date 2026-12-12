// german-language tasks 3 and 4: compound parts and separable verbs in
// lookup, and translations by language with indirect ones through English.
import 'dart:io';

import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:lexicon_sdk/testing.dart';
import 'package:test/test.dart';

void main() {
  late Directory dir;
  late LexiconSdk sdk;
  final de = LanguageCode('de');
  final en = LanguageCode('en');
  final vi = LanguageCode('vi');

  setUpAll(() async {
    dir = await Directory.systemTemp.createTemp('sdk_german');
    final file = File('${dir.path}/knowledge.db');
    await writeGermanSampleRelease(file);
    sdk = (await LexiconSdkBuilder().openFiles(knowledgeDatabase: file))
        .valueOrNull!;
  });
  tearDownAll(() async {
    await sdk.close();
    try {
      await dir.delete(recursive: true);
    } catch (_) {}
  });

  Future<LookupResult> look(String text, String word) async {
    final token = (await sdk.tokenize(text, de))
        .valueOrNull!
        .firstWhere((t) => t.text == word);
    return (await sdk.lookupToken(
            token,
            text,
            de,
            LookupContext(
                token: token,
                surroundingText: text,
                sourceLanguage: de,
                kind: LookupContextKind.example)))
        .valueOrNull!;
  }

  test('an unknown compound is looked up by its parts', () async {
    final r = await look('Die Haustür ist zu.', 'Haustür');
    expect([for (final c in r.candidates) c.lexeme.lemma], ['Haus', 'Tür']);
    expect(r.candidates.first.matchKind, LookupMatchKind.compoundPart);
    expect(r.compound?.parts, ['Haus', 'Tür']);
  });

  test('a split verb resolves to the separable verb first', () async {
    final r = await look('Ich rufe dich an.', 'rufe');
    expect([for (final c in r.candidates) c.lexeme.lemma],
        ['anrufen', 'rufen']);
    expect(r.candidates.first.matchKind, LookupMatchKind.separableVerb);
  });

  test('translations by language, with an indirect one through English',
      () async {
    final haus = StableId(GermanSample.hausLexeme);
    final r = (await sdk.knowledge
            .getTranslationsByLanguage(haus, languages: [vi, en]))
        .valueOrNull!;
    expect([for (final e in r) '${e.language.tag}:${e.translation.targetText}'],
        ['vi:nhà', 'en:house']);
    expect(r.first.isIndirect, isTrue);
    expect(r.first.viaSense?.id, StableId(GermanSample.houseSense));
    expect(r.first.viaTranslation?.id, StableId(GermanSample.houseToHaus));
    expect(r.last.isIndirect, isFalse);

    final direct = (await sdk.knowledge.getTranslationsByLanguage(haus,
            languages: [vi, en], includeIndirect: false))
        .valueOrNull!;
    expect([for (final e in direct) e.translation.targetText], ['house']);

    final missing =
        await sdk.knowledge.getTranslationsByLanguage(StableId('nope'));
    expect(missing.errorOrNull, isA<NotFoundError>());
  });
}
