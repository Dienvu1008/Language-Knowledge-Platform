// Phrasal verbs with an inflected verb in lookupToken (Quick Lookup L9b,
// ADR 0018): "looked up" gives "look up" for a tap on either word.
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_interactive_text/lexicon_interactive_text.dart';
import 'package:test/test.dart';

final en = LanguageCode('en');
final de = LanguageCode('de');
final src = StableId('src');

Lexeme lex(String id, String lemma, String pos, [LanguageCode? lang]) =>
    Lexeme(
        id: StableId(id),
        lemma: lemma,
        languageCode: lang ?? en,
        partOfSpeech: pos,
        sourceRecordId: src);

class _Lexemes implements LexemeRepository {
  _Lexemes(this.lexemes, this.forms);
  final List<Lexeme> lexemes;

  /// Form text -> ids of the lexemes that have it.
  final Map<String, List<String>> forms;
  final queries = <String>[];

  @override
  Future<List<Lexeme>> findByLemma(String lemma,
      {LanguageCode? languageCode}) async {
    queries.add('lemma $lemma');
    return [
      for (final l in lexemes)
        if (l.lemma == lemma &&
            (languageCode == null || l.languageCode == languageCode))
          l
    ];
  }

  @override
  Future<List<Lexeme>> findByForm(String formText,
      {LanguageCode? languageCode}) async {
    queries.add('form $formText');
    final ids = forms[formText] ?? const [];
    return [
      for (final l in lexemes)
        if (ids.contains(l.id.value) &&
            (languageCode == null || l.languageCode == languageCode))
          l
    ];
  }

  @override
  Future<Lexeme?> getById(StableId id) async => null;
  @override
  Future<List<LexemeForm>> getForms(StableId lexemeId) async => [];
  @override
  Future<SourceRecord?> getSourceRecord(StableId sourceRecordId) async => null;
}

class _Senses implements WordSenseRepository {
  @override
  Future<List<WordSense>> getByLexeme(StableId lexemeId) async => [];
  @override
  Future<WordSense?> getById(StableId id) async => null;
}

void main() {
  // Multiword headwords as the SDK registers them from the packs.
  const headwords = {
    'look up', 'give up', 'pick up', 'pick it up', 'up from',
    'look forward to', 'take care of', 'care of', 'run out', 'out of',
    'look it', //
  };
  final strategies = LanguageStrategyRegistry();
  registerBuiltInStrategies(strategies,
      englishLookup: multiwordLookupFromSet(headwords));
  final repo = _Lexemes([
    lex('look', 'look', 'verb'),
    lex('look-n', 'look', 'noun'),
    lex('looked-adj', 'looked', 'adj'),
    lex('look-up', 'look up', 'verb'),
    lex('look-it', 'look it', 'intj'),
    lex('give', 'give', 'verb'),
    lex('give-up', 'give up', 'verb'),
    lex('give-up-adj', 'give up', 'adj'),
    lex('pick', 'pick', 'verb'),
    lex('pick-up', 'pick up', 'verb'),
    lex('pick-up-n', 'pick up', 'noun'),
    lex('pick-it-up', 'pick it up', 'verb'),
    lex('up-from', 'up from', 'prep'),
    lex('up', 'up', 'adv'),
    lex('it', 'it', 'pron'),
    lex('forward', 'forward', 'adv'),
    lex('look-forward-to', 'look forward to', 'verb'),
    lex('take', 'take', 'verb'),
    lex('take-care-of', 'take care of', 'verb'),
    lex('care-of', 'care of', 'prep'),
    lex('run', 'run', 'verb'),
    lex('run-out', 'run out', 'verb'),
    lex('out-of', 'out of', 'prep'),
    lex('tired', 'tired', 'adj'),
    lex('kind', 'Kind', 'noun', de),
  ], {
    'looked': ['look', 'look-n'],
    'looking': ['look'],
    'gave': ['give'],
    'picked': ['pick'],
    'took': ['take'],
    'ran': ['run'],
    'Kinder': ['kind'],
  });
  final engine = DefaultLookupEngine(
      strategies: strategies, lexemes: repo, senses: _Senses());

  // Looks up the token of [text] whose text is [word] (as the SDK's
  // tokenizer cuts the sentence), at its [nth] occurrence.
  Future<LookupResult> tap(String text, String word,
      {LanguageCode? lang, int nth = 0}) {
    final language = lang ?? en;
    final tokens = engine.tokenize(text, language);
    final token = tokens.where((t) => t.text == word).elementAt(nth);
    return engine.lookupToken(
        token,
        text,
        language,
        LookupContext(
            token: token,
            surroundingText: text,
            sourceLanguage: language,
            kind: LookupContextKind.example));
  }

  List<String> ids(LookupResult r) =>
      [for (final c in r.candidates) c.lexeme.id.value];

  group('the tokenizer is unchanged', () {
    test('inflected verb and particle stay two tokens', () {
      expect([for (final t in engine.tokenize('I looked up the word', en)) t.text],
          ['I', 'looked', 'up', 'the', 'word']);
    });
  });

  group('contiguous inflected verb + particle', () {
    test('"looked" in "I looked up the word" gives "look up" first', () async {
      final r = await tap('I looked up the word in a dictionary.', 'looked');
      expect(r.candidates.first.lexeme.id.value, 'look-up');
      expect(r.candidates.first.matchKind, LookupMatchKind.multiword);
      expect(r.phrase!.text, 'looked up');
      expect((r.phrase!.start, r.phrase!.end), (2, 11));
      // L9a: the inflected form and the adjective are still there, and
      // "look" stays within the first three (Quick Lookup A-03 #5).
      expect(ids(r), containsAll(['look', 'looked-adj']));
      expect(ids(r).take(3), contains('look'));
      expect(r.candidates.firstWhere((c) => c.lexeme.id.value == 'look').matchKind,
          LookupMatchKind.inflectedForm);
    });

    test('"up" in the same sentence gives the same phrase', () async {
      final r = await tap('I looked up the word in a dictionary.', 'up');
      expect(r.candidates.first.lexeme.id.value, 'look-up');
      expect(r.phrase!.text, 'looked up');
      expect(ids(r), contains('up'));
    });

    test('"gave up" gives the verb "give up" only', () async {
      for (final word in ['gave', 'up']) {
        final r = await tap('He gave up smoking last year.', word);
        expect(r.candidates.first.lexeme.id.value, 'give-up', reason: word);
        expect(ids(r), isNot(contains('give-up-adj')), reason: word);
        expect(r.phrase!.text, 'gave up');
      }
    });

    test('three-word phrase, tapped on any word', () async {
      for (final word in ['looking', 'forward']) {
        final r = await tap('They are looking forward to the trip.', word);
        expect(r.candidates.first.lexeme.id.value, 'look-forward-to',
            reason: word);
        expect(r.phrase!.text, 'looking forward to');
      }
    });

    test('a non-particle second word is found from the verb only', () async {
      final r = await tap('We took care of the garden.', 'took');
      expect(r.candidates.first.lexeme.id.value, 'take-care-of');
      expect(r.phrase!.text, 'took care of');
      // "care of" is a token of its own; its first word is no particle.
      final c = await tap('We took care of the garden.', 'care of');
      expect(c.candidates.first.lexeme.id.value, 'care-of');
      expect(c.phrase, isNull);
    });

    test('a multiword token starting with a particle', () async {
      final r = await tap('She ran out of patience.', 'out of');
      expect(r.candidates.first.lexeme.id.value, 'run-out');
      expect(r.phrase!.text, 'ran out');
      expect(ids(r), contains('out-of'));
    });
  });

  group('object pronoun between verb and particle', () {
    test('"picked it up" is "pick up" from the verb and the particle',
        () async {
      for (final word in ['picked', 'up from']) {
        final r = await tap('She picked it up from the floor.', word);
        expect(r.candidates.first.lexeme.id.value, 'pick-up', reason: word);
        expect(ids(r), isNot(contains('pick-up-n')), reason: word);
        expect(r.phrase!.text, 'picked it up', reason: word);
      }
    });

    test('"looked it up" is "look up", not the headword "look it"', () async {
      for (final word in ['looked', 'up']) {
        final r = await tap('I looked it up online.', word);
        expect(r.candidates.first.lexeme.id.value, 'look-up', reason: word);
        expect(r.phrase!.text, 'looked it up', reason: word);
      }
    });

    test('the base form with a pronoun in between', () async {
      // "give it up" is no headword, so the tokenizer keeps three tokens.
      for (final word in ['give', 'up']) {
        final r = await tap('Please give it up now.', word);
        expect(r.candidates.first.lexeme.id.value, 'give-up', reason: word);
        expect(r.phrase!.text, 'give it up', reason: word);
      }
      // A base-form headword with the pronoun is one token already.
      expect([for (final t in engine.tokenize('Please pick it up now.', en)) t.text],
          contains('pick it up'));
    });

    test('a tap on the pronoun gives the pronoun', () async {
      final r = await tap('She picked it up from the floor.', 'it');
      expect(r.candidates.first.lexeme.id.value, 'it');
      expect(r.phrase, isNull);
    });

    test('a noun phrase object is not recognized (ADR 0018)', () async {
      final r = await tap('She picked the book up.', 'picked');
      expect(ids(r), isNot(contains('pick-up')));
      expect(r.phrase, isNull);
    });
  });

  group('unchanged cases', () {
    test('"looked" without a particle still gives "look" (L9a)', () async {
      final r = await tap('She looked tired after work.', 'looked');
      expect(r.candidates.any((c) => c.matchKind == LookupMatchKind.multiword),
          isFalse);
      expect(r.phrase, isNull);
      expect(ids(r), containsAll(['look', 'looked-adj']));
    });

    test('punctuation between verb and particle stops the phrase', () async {
      final r = await tap('He looked, up there.', 'looked');
      expect(r.phrase, isNull);
      expect(ids(r), isNot(contains('look-up')));
    });

    test('a base-form phrase is one token, found as before', () async {
      final r = await tap('He decided to give up smoking.', 'give up');
      expect(r.candidates.first.lexeme.id.value, 'give-up');
      expect(r.candidates.first.matchKind, LookupMatchKind.exactLemma);
      expect(r.phrase, isNull);
    });

    test('German "Kinder" still gives "Kind"', () async {
      final r = await tap('Die Kinder spielen.', 'Kinder', lang: de);
      expect(ids(r), ['kind']);
      expect(r.candidates.single.matchKind, LookupMatchKind.inflectedForm);
      expect(r.phrase, isNull);
    });

    test('a tap on an ordinary word adds no query beyond its own', () async {
      repo.queries.clear();
      await tap('The bank of the river.', 'bank');
      expect(repo.queries.where((q) => !q.endsWith(' bank')), isEmpty);
    });
  });
}
