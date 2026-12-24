import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_interactive_text/lexicon_interactive_text.dart';
import 'package:test/test.dart';

final en = LanguageCode('en');
final src = StableId('src');

Lexeme lex(String id, String lemma) => Lexeme(
    id: StableId(id),
    lemma: lemma,
    languageCode: en,
    partOfSpeech: 'x',
    sourceRecordId: src);

class _Lexemes implements LexemeRepository {
  _Lexemes(this.lexemes, this.forms);
  final List<Lexeme> lexemes;
  final Map<String, String> forms;

  @override
  Future<List<Lexeme>> findByLemma(String lemma, {LanguageCode? languageCode}) async =>
      [for (final l in lexemes) if (l.lemma == lemma) l];
  @override
  Future<List<Lexeme>> findByForm(String formText, {LanguageCode? languageCode}) async =>
      [for (final l in lexemes) if (forms[formText] == l.id.value) l];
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

LookupEntry entry(String word, List<String> ids, {int selected = 0}) {
  final token = Token(text: word, start: 0, end: word.length, language: en);
  final ctx = LookupContext(
      token: token,
      surroundingText: word,
      sourceLanguage: en,
      kind: LookupContextKind.definition);
  return LookupEntry(
    result: LookupResult(
      token: token,
      context: ctx,
      candidates: [
        for (final id in ids)
          LookupCandidate(
            lexeme: lex(id, word),
            senses: const [],
            matchKind: LookupMatchKind.exactLemma,
            relevance: 0,
          ),
      ],
      isAmbiguous: ids.length > 1,
    ),
    selectedCandidateIndex: selected,
  );
}

void main() {
  group('tokenisation', () {
    final english = EnglishStrategy(
        lookup: multiwordLookupFromSet({'look up', 'look up to', 'in spite of'}));

    List<String> toks(LanguageStrategy s, String t) => [for (final x in s.tokenize(t)) x.text];

    test('keeps contractions and hyphenated words whole', () {
      expect(toks(EnglishStrategy(), "don't stop well-known"),
          ["don't", 'stop', 'well-known']);
    });

    test('longest multiword match wins over shorter one', () {
      expect(toks(english, 'I look up to her'), ['I', 'look up to', 'her']);
    });

    test('multiword is matched case-insensitively and spans are original text', () {
      final t = english.tokenize('Look   UP now');
      expect(t.first.text, 'Look   UP');
      expect(t.first.start, 0);
      expect(t.first.end, 9);
    });

    test('punctuation between words prevents a multiword merge', () {
      expect(toks(english, 'look, up'), ['look', 'up']);
    });

    test('empty and whitespace-only input yield no tokens', () {
      expect(english.tokenize(''), isEmpty);
      expect(english.tokenize('   '), isEmpty);
    });

    test('Vietnamese tokenises syllables and merges known headwords', () {
      final vi = VietnameseStrategy(lookup: multiwordLookupFromSet({'sinh viên'}));
      expect(toks(vi, 'Tôi là sinh viên'), ['Tôi', 'là', 'sinh viên']);
      expect(toks(VietnameseStrategy(), 'sinh viên'), ['sinh', 'viên']);
    });
  });

  group('lookup engine', () {
    final strategies = LanguageStrategyRegistry();
    registerBuiltInStrategies(strategies,
        englishLookup: multiwordLookupFromSet({'look up'}));
    final engine = DefaultLookupEngine(
      strategies: strategies,
      lexemes: _Lexemes([
        lex('run', 'run'),
        lex('run2', 'run'),
        lex('look-up', 'look up'),
        lex('look', 'look'),
        lex('go', 'go'),
        lex('looked', 'looked'),
      ], {'went': 'go', 'run': 'run', 'looked': 'look'}),
      senses: _Senses(),
    );

    Future<LookupResult> look(String text, String word,
        [LookupContextKind kind = LookupContextKind.example]) {
      final start = text.indexOf(word);
      final token = Token(text: word, start: start, end: start + word.length, language: en);
      return engine.lookupToken(token, text, en,
          LookupContext(token: token, surroundingText: text, sourceLanguage: en, kind: kind));
    }

    test('irregular inflected form resolves to its lemma', () async {
      final r = await look('She went home', 'went');
      expect(r.candidates.single.lexeme.id.value, 'go');
      expect(r.candidates.single.matchKind, LookupMatchKind.inflectedForm);
      expect(r.isAmbiguous, isFalse);
      expect(r.isNotFound, isFalse);
    });

    test('a form that is also a lemma returns both (Requirement 6.6)', () async {
      final r = await look('I looked at it', 'looked');
      expect({for (final c in r.candidates) c.lexeme.id.value: c.matchKind}, {
        'looked': LookupMatchKind.exactLemma,
        'look': LookupMatchKind.inflectedForm,
      });
      expect(r.isAmbiguous, isTrue);
    });

    test('same-lemma homographs are ambiguous with all candidates kept', () async {
      final r = await look('I run', 'run');
      expect(r.isAmbiguous, isTrue);
      expect(r.candidates.map((c) => c.lexeme.id.value).toSet(), {'run', 'run2'});
    });

    test('multiword candidate ranks first for a word inside it', () async {
      final r = await look('Please look up this', 'look');
      expect(r.candidates.first.lexeme.lemma, 'look up');
      expect(r.candidates.first.matchKind, LookupMatchKind.multiword);
      expect(r.candidates.map((c) => c.lexeme.lemma), contains('look'));
    });

    test('Vietnamese forms are read only when no lemma matches', () async {
      final vi = LanguageCode('vi');
      Lexeme viLex(String id, String lemma) => Lexeme(
          id: StableId(id),
          lemma: lemma,
          languageCode: vi,
          partOfSpeech: 'x',
          sourceRecordId: src);
      final viEngine = DefaultLookupEngine(
        strategies: strategies,
        lexemes: _Lexemes([viLex('cai', 'cái'), viLex('bong', 'bóng')],
            {'cái': 'bong', 'bong2': 'bong'}),
        senses: _Senses(),
      );
      Future<LookupResult> viLook(String word) {
        final token = Token(text: word, start: 0, end: word.length, language: vi);
        return viEngine.lookupToken(token, word, vi,
            LookupContext(token: token, surroundingText: word, sourceLanguage: vi, kind: LookupContextKind.example));
      }
      expect([for (final c in (await viLook('cái')).candidates) c.lexeme.id.value], ['cai']);
      expect((await viLook('bong2')).candidates.single.matchKind, LookupMatchKind.inflectedForm);
    });

    test('unknown word is not found and not ambiguous', () async {
      final r = await look('a qqq b', 'qqq');
      expect(r.isNotFound, isTrue);
      expect(r.isAmbiguous, isFalse);
      expect(r.candidates, isEmpty);
    });
  });

  group('session', () {
    test('back on an inactive session stays inactive', () {
      expect(LookupSession.empty().back().isActive, isFalse);
      expect(LookupSession.empty().top, isNull);
    });

    test('push order is preserved and back pops only the top', () {
      final s = LookupSession.empty()
          .push(entry('a', ['la']))
          .push(entry('b', ['lb']))
          .push(entry('c', ['lc']));
      expect([for (final e in s.entries) e.context.token.text], ['a', 'b', 'c']);
      expect(s.back().top!.context.token.text, 'b');
      expect(s.depth, 3);
    });

    test('selectCandidate on inactive session throws; out of range throws', () {
      expect(() => LookupSession.empty().selectCandidate(0), throwsStateError);
      final s = LookupSession.empty().push(entry('bank', ['b1', 'b2']));
      expect(() => s.selectCandidate(2), throwsRangeError);
    });

    test('not-found entry has no selection and open-in-full-page gives no intent', () {
      final s = LookupSession.empty().push(entry('zz', []));
      expect(s.top!.selectedStableId, isNull);
      final (intent, next) = s.openInFullPage();
      expect(intent, isNull);
      expect(next, same(s));
    });

    test('open in full page uses the selected candidate of an ambiguous entry', () {
      final s = LookupSession.empty()
          .push(entry('bank', ['b1', 'b2']))
          .selectCandidate(1);
      final (intent, next) = s.openInFullPage();
      expect(intent, OpenFullPageIntent(StableId('b2')));
      expect(next.isActive, isFalse);
    });
  });

  group('controller', () {
    test('openInFullPage with nothing selectable keeps session and emits nothing',
        () async {
      final c = LookupSessionController();
      final emitted = <OpenFullPageIntent>[];
      c.intents.listen(emitted.add);
      c.tap('p', entry('zz', []));
      expect(c.openInFullPage('p'), isNull);
      expect(c.isActive('p'), isTrue);
      expect(c.openInFullPage('none'), isNull);
      await Future<void>.delayed(Duration.zero);
      expect(emitted, isEmpty);
      await c.dispose();
    });

    test('ending one page does not affect another; one session per page', () {
      final c = LookupSessionController();
      c.tap('p1', entry('a', ['la']));
      c.tap('p2', entry('b', ['lb']));
      c.end('p1');
      expect(c.isActive('p1'), isFalse);
      expect(c.isActive('p2'), isTrue);
      // Re-tapping p1 starts a fresh single-entry session.
      expect(c.tap('p1', entry('c', ['lc'])).depth, 1);
    });

    test('opening full page on one page leaves other pages untouched', () async {
      final c = LookupSessionController();
      c.tap('p1', entry('a', ['la']));
      c.tap('p2', entry('b', ['lb']));
      c.openInFullPage('p1');
      expect(c.isActive('p1'), isFalse);
      expect(c.sessionFor('p2').depth, 1);
      await c.dispose();
    });

    test('selectCandidate via controller updates the selected id', () {
      final c = LookupSessionController();
      c.tap('p', entry('bank', ['b1', 'b2']));
      c.selectCandidate('p', 1);
      expect(c.sessionFor('p').top!.selectedStableId, StableId('b2'));
    });
  });
}
