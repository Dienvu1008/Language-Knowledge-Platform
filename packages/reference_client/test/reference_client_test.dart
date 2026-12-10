// Widget tests for the Reference_Client (Requirements 7.7, 17.5, 17.7).
//
// The SDK is built with LexiconSdkBuilder over in-memory fakes of the
// lexicon_core repository interfaces, so the tests import only lexicon_sdk
// among the platform packages and touch no network or file.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:reference_client/reference_client.dart';

final _en = LanguageCode('en');
final _src = StableId('src');

Lexeme _lexeme(String id, String lemma) => Lexeme(
    id: StableId(id),
    lemma: lemma,
    languageCode: _en,
    partOfSpeech: 'verb',
    sourceRecordId: _src);

WordSense _sense(String id, String lexemeId, String def) => WordSense(
    id: StableId(id),
    lexemeId: StableId(lexemeId),
    definitionText: def,
    definitionLanguageCode: _en,
    senseOrder: 0,
    sourceRecordId: _src);

final _lexemes = {
  'run': _lexeme('lex-run', 'run'),
  'sprint': _lexeme('lex-sprint', 'sprint'),
  'move': _lexeme('lex-move', 'move'),
};

// run -> "sprint" -> "move" -> "fast" (no entry).
final _senses = {
  'lex-run': [_sense('s-run-1', 'lex-run', 'to sprint quickly')],
  'lex-sprint': [_sense('s-sprint-1', 'lex-sprint', 'to move fast')],
  'lex-move': [_sense('s-move-1', 'lex-move', 'to change place')],
};

class _FakeLexemes implements LexemeRepository {
  @override
  Future<Lexeme?> getById(StableId id) async => [
        for (final l in _lexemes.values)
          if (l.id == id) l
      ].firstOrNull;
  @override
  Future<List<Lexeme>> findByLemma(String lemma,
          {LanguageCode? languageCode}) async =>
      [if (_lexemes[lemma] != null) _lexemes[lemma]!];
  @override
  Future<List<LexemeForm>> getForms(StableId lexemeId) async => const [];
  @override
  Future<List<Lexeme>> findByForm(String formText,
          {LanguageCode? languageCode}) async =>
      const [];
  @override
  Future<SourceRecord?> getSourceRecord(StableId sourceRecordId) async =>
      SourceRecord(
          id: sourceRecordId,
          provenance: ProvenanceRecord(
              sourceName: 'Wikt',
              licenseId: 'CC-BY-SA-4.0',
              attributionText: 'From Wiktionary, CC BY-SA 4.0',
              languageCode: _en,
              importTimestamp: DateTime.utc(2025),
              datasetVersion: '1',
              verificationStatus: VerificationStatus.unverified,
              contentOrigin: ContentOrigin.imported));
}

class _FakeSenses implements WordSenseRepository {
  @override
  Future<WordSense?> getById(StableId id) async => [
        for (final s in _senses.values.expand((e) => e))
          if (s.id == id) s
      ].firstOrNull;
  @override
  Future<List<WordSense>> getByLexeme(StableId lexemeId) async =>
      _senses[lexemeId.value] ?? const [];
}

class _FakeTranslations implements TranslationRepository {
  @override
  Future<List<Translation>> getByWordSense(StableId wordSenseId) async =>
      const [];
  @override
  Future<List<Translation>> getByLexeme(StableId lexemeId) async => const [];
}

class _FakePronunciations implements PronunciationRepository {
  @override
  Future<List<Pronunciation>> getByLexeme(StableId lexemeId) async => const [];
  @override
  Future<List<Pronunciation>> getByLexemeForm(StableId lexemeFormId) async =>
      const [];
}

class _FakeExamples implements ExampleRepository {
  @override
  Future<List<ExampleSentence>> getByWordSense(StableId wordSenseId) async =>
      const [];
  @override
  Future<List<ExampleSentence>> getByLexeme(StableId lexemeId) async =>
      const [];
  @override
  Future<List<ExampleSentence>> getTranslations(StableId exampleId) async =>
      const [];
}

class _FakeRelations implements WordRelationRepository {
  @override
  Future<List<WordRelation>> getFromLexeme(StableId lexemeId,
          {WordRelationType? type}) async =>
      const [];
}

class _FakeSearch implements SearchEngine {
  @override
  Future<List<SearchResult>> search(String query,
          {LanguageCode? sourceLanguage,
          LanguageCode? targetLanguage,
          int limit = 20}) async =>
      [
        for (final l in _lexemes.values)
          if (l.lemma == query.trim())
            SearchResult(
                entityType: SearchEntityType.lexeme,
                matchedField: MatchedField.headword,
                matchKind: MatchKind.exact,
                stableId: l.id,
                lexemeId: l.id,
                headword: l.lemma,
                gloss: _senses[l.id.value]!.first.definitionText,
                languageCode: _en),
      ];
  @override
  Future<List<String>> autocomplete(String prefix,
          {LanguageCode? sourceLanguage, int limit = 10}) async =>
      const [];
}

class _FakeLookup implements LookupEngine {
  static final _word = RegExp(r'[A-Za-z]+');
  @override
  List<Token> tokenize(String text, LanguageCode sourceLanguage) => [
        for (final m in _word.allMatches(text))
          Token(
              text: m.group(0)!,
              start: m.start,
              end: m.end,
              language: sourceLanguage),
      ];
  @override
  Future<LookupResult> lookupToken(Token token, String surroundingText,
      LanguageCode sourceLanguage, LookupContext context) async {
    final lexeme = _lexemes[token.text];
    return LookupResult(
        token: token,
        context: context,
        candidates: [
          if (lexeme != null)
            LookupCandidate(
                lexeme: lexeme,
                senses: _senses[lexeme.id.value]!,
                matchKind: LookupMatchKind.exactLemma,
                relevance: 0),
        ],
        isAmbiguous: false);
  }
}

LexiconSdk _buildSdk() => (LexiconSdkBuilder()
      ..withSearch(_FakeSearch())
      ..withLookup(_FakeLookup())
      ..withRepositories(RepositorySet(
        lexemes: _FakeLexemes(),
        wordSenses: _FakeSenses(),
        translations: _FakeTranslations(),
        pronunciations: _FakePronunciations(),
        examples: _FakeExamples(),
        wordRelations: _FakeRelations(),
      )))
    .build();

Future<void> _openDetail(WidgetTester tester, LexiconSdk sdk, String id) async {
  await tester.pumpWidget(MaterialApp(
      home: LexemeDetailScreen(sdk: sdk, lexemeId: StableId(id))));
  await tester.pumpAndSettle();
}

Future<void> _tapWord(WidgetTester tester, String word) async {
  await tester.tapOnText(find.textRange.ofSubstring(word).first);
  await tester.pumpAndSettle();
}

void _expectSingleSheet() {
  expect(find.byKey(const Key('lookup-sheet')), findsOneWidget);
  expect(find.byType(BottomSheet), findsOneWidget);
  expect(find.byType(Dialog), findsNothing);
  expect(find.byType(ModalBarrier).evaluate().where((e) {
    final b = e.widget as ModalBarrier;
    return b.dismissible;
  }), isEmpty);
}

void main() {
  testWidgets('nested lookups reuse one bottom sheet and back pops entries',
      (tester) async {
    await _openDetail(tester, _buildSdk(), 'lex-run');
    expect(find.byKey(const Key('lookup-sheet')), findsNothing);

    await _tapWord(tester, 'sprint');
    _expectSingleSheet();
    expect(tester.widget<Text>(find.byKey(const Key('lookup-token'))).data,
        'sprint');

    // Nested lookup from inside the sheet: still one sheet.
    await _tapWord(tester, 'move');
    _expectSingleSheet();
    expect(tester.widget<Text>(find.byKey(const Key('lookup-token'))).data,
        'move');

    // Back returns to the previous entry, then ends the session.
    await tester.tap(find.byKey(const Key('lookup-back')));
    await tester.pumpAndSettle();
    _expectSingleSheet();
    expect(tester.widget<Text>(find.byKey(const Key('lookup-token'))).data,
        'sprint');

    await tester.tap(find.byKey(const Key('lookup-back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lookup-sheet')), findsNothing);
    expect(find.byKey(const Key('headword')), findsOneWidget);
  });

  testWidgets('system back pops nested lookup before leaving the page',
      (tester) async {
    await _openDetail(tester, _buildSdk(), 'lex-run');
    await _tapWord(tester, 'sprint');
    await _tapWord(tester, 'move');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(const Key('lookup-token'))).data,
        'sprint');
    expect(find.byKey(const Key('headword')), findsOneWidget);
  });

  testWidgets('shows source and license attribution for lexeme and sense',
      (tester) async {
    await _openDetail(tester, _buildSdk(), 'lex-run');
    for (final key in ['lexeme-attribution', 'attribution-s-run-1']) {
      final text = find.descendant(
          of: find.byKey(Key(key)), matching: find.byType(Text));
      final shown = tester.widget<Text>(text).data!;
      expect(shown, contains('Wikt'));
      expect(shown, contains('CC-BY-SA-4.0'));
      expect(shown, contains('From Wiktionary, CC BY-SA 4.0'));
    }
  });

  testWidgets('offline: lookup without a match shows no result in the sheet',
      (tester) async {
    await _openDetail(tester, _buildSdk(), 'lex-run');
    await _tapWord(tester, 'sprint');
    await _tapWord(tester, 'move');
    // "fast" in the definition of "sprint" is not in the local data.
    await tester.tap(find.byKey(const Key('lookup-back')));
    await tester.pumpAndSettle();
    await _tapWord(tester, 'fast');
    _expectSingleSheet();
    expect(find.byKey(const Key('lookup-no-result')), findsOneWidget);
    expect(find.text('No result'), findsOneWidget);
    expect(tester.widget<IconButton>(find.byKey(const Key('lookup-open-full'))).onPressed,
        isNull);
  });

  testWidgets('offline: search with no local match shows no result',
      (tester) async {
    await tester.pumpWidget(ReferenceApp(sdk: _buildSdk()));
    await tester.enterText(find.byKey(const Key('search-field')), 'zzzz');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('no-result')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('search-field')), 'run');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('no-result')), findsNothing);
    expect(find.byKey(const Key('result-lex-run')), findsOneWidget);
  });

  testWidgets('offline: unknown entry shows no result', (tester) async {
    await _openDetail(tester, _buildSdk(), 'lex-missing');
    expect(find.byKey(const Key('no-result')), findsOneWidget);
  });
}
