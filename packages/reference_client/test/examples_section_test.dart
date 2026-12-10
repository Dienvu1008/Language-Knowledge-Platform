// Widget test for the lexeme Examples section (PM-1 Requirement 6.5):
// linked Tatoeba sentences with their translations and per-sentence credit.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:reference_client/reference_client.dart';

final _en = LanguageCode('en');
final _vi = LanguageCode('vi');

final _house = Lexeme(
    id: StableId('house'),
    lemma: 'house',
    languageCode: _en,
    partOfSpeech: 'noun',
    sourceRecordId: StableId('dict'));

final _sentence = ExampleSentence(
    id: StableId('e1'),
    lexemeId: StableId('house'),
    text: 'My house is big.',
    languageCode: _en,
    sourceRecordId: StableId('t1'));

final _translation = ExampleSentence(
    id: StableId('e2'),
    lexemeId: StableId('nha'),
    text: 'Nhà tôi to.',
    languageCode: _vi,
    sourceRecordId: StableId('t2'));

const _credits = {
  'dict': ('Dict', 'CC-BY-SA-4.0', 'Dictionary contributors'),
  't1': ('tatoeba', 'CC-BY-2.0-FR', 'Tatoeba sentence #1 by ann'),
  't2': ('tatoeba', 'CC0-1.0', 'Tatoeba sentence #2, CC0 1.0.'),
};

class _Lexemes implements LexemeRepository {
  @override
  Future<Lexeme?> getById(StableId id) async => id == _house.id ? _house : null;
  @override
  Future<List<Lexeme>> findByLemma(String lemma,
          {LanguageCode? languageCode}) async =>
      const [];
  @override
  Future<List<LexemeForm>> getForms(StableId lexemeId) async => const [];
  @override
  Future<List<Lexeme>> findByForm(String formText,
          {LanguageCode? languageCode}) async =>
      const [];
  @override
  Future<SourceRecord?> getSourceRecord(StableId id) async {
    final c = _credits[id.value];
    if (c == null) return null;
    return SourceRecord(
        id: id,
        provenance: ProvenanceRecord(
            sourceName: c.$1,
            licenseId: c.$2,
            attributionText: c.$3,
            languageCode: _en,
            importTimestamp: DateTime.utc(2026),
            datasetVersion: '1',
            verificationStatus: VerificationStatus.unverified,
            contentOrigin: ContentOrigin.imported));
  }
}

class _Senses implements WordSenseRepository {
  @override
  Future<WordSense?> getById(StableId id) async => null;
  @override
  Future<List<WordSense>> getByLexeme(StableId lexemeId) async => const [];
}

class _Translations implements TranslationRepository {
  @override
  Future<List<Translation>> getByWordSense(StableId id) async => const [];
  @override
  Future<List<Translation>> getByLexeme(StableId id) async => const [];
}

class _Pronunciations implements PronunciationRepository {
  @override
  Future<List<Pronunciation>> getByLexeme(StableId id) async => const [];
  @override
  Future<List<Pronunciation>> getByLexemeForm(StableId id) async => const [];
}

class _Examples implements ExampleRepository {
  @override
  Future<List<ExampleSentence>> getByWordSense(StableId id) async => const [];
  @override
  Future<List<ExampleSentence>> getByLexeme(StableId id) async =>
      id == _house.id ? [_sentence] : const [];
  @override
  Future<List<ExampleSentence>> getTranslations(StableId id) async =>
      id == _sentence.id ? [_translation] : const [];
}

class _Relations implements WordRelationRepository {
  @override
  Future<List<WordRelation>> getFromLexeme(StableId lexemeId,
          {WordRelationType? type}) async =>
      const [];
}

void main() {
  testWidgets('Examples section shows sentence, translation and credits',
      (tester) async {
    final sdk = (LexiconSdkBuilder()
          ..withRepositories(RepositorySet(
            lexemes: _Lexemes(),
            wordSenses: _Senses(),
            translations: _Translations(),
            pronunciations: _Pronunciations(),
            examples: _Examples(),
            wordRelations: _Relations(),
          )))
        .build();
    await tester.pumpWidget(
        MaterialApp(home: LexemeDetailScreen(sdk: sdk, lexemeId: _house.id)));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('examples-heading')), findsOneWidget);
    expect(find.byKey(const Key('lexeme-example-e1')), findsOneWidget);
    expect(find.textContaining('My house is big.', findRichText: true),
        findsOneWidget);
    expect(find.textContaining('Nhà tôi to.', findRichText: true),
        findsOneWidget);
    final credit = tester
        .widget<Text>(find.byKey(const Key('example-attribution-e1')))
        .data!;
    expect(credit, contains('Tatoeba sentence #1 by ann (CC-BY-2.0-FR)'));
    expect(credit, contains('Tatoeba sentence #2, CC0 1.0. (CC0-1.0)'));
  });
}
