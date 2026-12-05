import 'package:lexicon_core/lexicon_core.dart';
import 'package:test/test.dart';

class _UpperStrategy implements LanguageStrategy {
  @override
  List<TextSpanToken> tokenize(String text) => const [];
  @override
  String normalize(String text) => text.toUpperCase();
}

void main() {
  final en = LanguageCode('en');
  final vi = LanguageCode('vi');
  StableId id(String s) => StableId(s);

  group('LanguageCode (Req 1.3)', () {
    test('accepts well-formed tags and canonicalizes case', () {
      expect(LanguageCode('EN').tag, 'en');
      expect(LanguageCode('zh-hant-tw').tag, 'zh-Hant-TW');
      expect(LanguageCode('es-419').tag, 'es-419');
      expect(LanguageCode('en-US').language, 'en');
    });

    test('rejects invalid formats', () {
      for (final bad in [
        '',
        'e',
        'english1',
        'en_US',
        'en-',
        '-en',
        'en--US',
        '123',
        'en US',
        'en-a',
        'en-x',
        'toolonglang-US',
      ]) {
        expect(LanguageCode.isValid(bad), isFalse, reason: bad);
        final r = LanguageCode.parse(bad);
        expect(r.isFailure, isTrue, reason: bad);
        expect(r.errorOrNull, isA<ValidationError>());
      }
    });

    test('factory throws ArgumentError on invalid input', () {
      expect(() => LanguageCode('en_US'), throwsArgumentError);
    });

    test('equality is by canonical tag', () {
      expect(LanguageCode('EN'), LanguageCode('en'));
      expect(LanguageCode('en').hashCode, LanguageCode('EN').hashCode);
    });
  });

  group('StableId (Req 1.6, 1.7)', () {
    test('rejects empty, whitespace and control characters', () {
      for (final bad in ['', ' ', 'a b', 'a\tb', 'a\n', '\u0000x']) {
        expect(StableId.parse(bad).isFailure, isTrue, reason: bad);
      }
      expect(() => StableId(''), throwsArgumentError);
    });

    test('accepts opaque values', () {
      expect(StableId('lex:en:0001').value, 'lex:en:0001');
    });
  });

  group('Entity required fields', () {
    test('Language requires non-empty name', () {
      expect(() => Language(code: en, name: ''), throwsArgumentError);
      expect(() => Language(code: en, name: '  '), throwsArgumentError);
      expect(Language(code: en, name: 'English').name, 'English');
    });

    test('Lexeme requires lemma (Req 1.6)', () {
      expect(
          () => Lexeme(
              id: id('l1'),
              lemma: '',
              languageCode: en,
              partOfSpeech: 'noun',
              sourceRecordId: id('s1')),
          throwsArgumentError);
      final l = Lexeme(
          id: id('l1'),
          lemma: 'run',
          languageCode: en,
          partOfSpeech: 'verb',
          sourceRecordId: id('s1'));
      expect(l.media, isEmpty);
      expect(() => l.media.add(MediaAsset(
              id: id('m'),
              mediaType: 'image',
              licenseId: 'CC0',
              attributionText: '',
              sourceReference: 'x')),
          throwsUnsupportedError);
    });

    test('WordSense requires definition and non-negative order (Req 1.7)', () {
      WordSense make(String def, int order) => WordSense(
          id: id('w1'),
          lexemeId: id('l1'),
          definitionText: def,
          definitionLanguageCode: en,
          senseOrder: order,
          sourceRecordId: id('s1'));
      expect(() => make('', 0), throwsArgumentError);
      expect(() => make('to move', -1), throwsArgumentError);
      expect(make('to move', 0).senseOrder, 0);
    });

    test('MediaAsset requires type, license and source reference', () {
      MediaAsset make({String type = 'image', String lic = 'CC0', String src = 'u'}) =>
          MediaAsset(
              id: id('m1'),
              mediaType: type,
              licenseId: lic,
              attributionText: '',
              sourceReference: src);
      expect(() => make(type: ''), throwsArgumentError);
      expect(() => make(lic: ''), throwsArgumentError);
      expect(() => make(src: ''), throwsArgumentError);
      expect(make().licenseId, 'CC0');
    });

    test('LexemeForm requires formText', () {
      expect(
          () => LexemeForm(
              id: id('f1'),
              lexemeId: id('l1'),
              formText: '',
              kind: LexemeFormKind.plural,
              sourceRecordId: id('s1')),
          throwsArgumentError);
    });

    test('Pronunciation requires ipa and a lexeme or form reference', () {
      expect(
          () => Pronunciation(
              id: id('p1'), lexemeId: id('l1'), ipa: '', sourceRecordId: id('s')),
          throwsArgumentError);
      expect(
          () => Pronunciation(id: id('p1'), ipa: '/x/', sourceRecordId: id('s')),
          throwsArgumentError);
      expect(
          Pronunciation(
                  id: id('p1'),
                  lexemeFormId: id('f1'),
                  ipa: '/x/',
                  sourceRecordId: id('s'))
              .ipa,
          '/x/');
    });

    test('ExampleSentence requires text and a sense or lexeme reference', () {
      expect(
          () => ExampleSentence(
              id: id('e1'),
              lexemeId: id('l1'),
              text: '',
              languageCode: en,
              sourceRecordId: id('s')),
          throwsArgumentError);
      expect(
          () => ExampleSentence(
              id: id('e1'),
              text: 'Hi.',
              languageCode: en,
              sourceRecordId: id('s')),
          throwsArgumentError);
    });

    test('Translation requires targetText', () {
      expect(
          () => Translation.forSense(
              id: id('t1'),
              wordSenseId: id('w1'),
              targetText: '',
              targetLanguageCode: vi,
              sourceRecordId: id('s')),
          throwsArgumentError);
    });
  });

  group('Translation linking (Req 1.4, 1.5)', () {
    test('forSense sets senseUnknown false; forLexeme sets true', () {
      final a = Translation.forSense(
          id: id('t1'),
          wordSenseId: id('w1'),
          targetText: 'chạy',
          targetLanguageCode: vi,
          sourceRecordId: id('s'));
      final b = Translation.forLexeme(
          id: id('t2'),
          lexemeId: id('l1'),
          targetText: 'chạy',
          targetLanguageCode: vi,
          sourceRecordId: id('s'));
      expect(a.senseUnknown, isFalse);
      expect(a.lexemeId, isNull);
      expect(b.senseUnknown, isTrue);
      expect(b.wordSenseId, isNull);
    });

    test('create returns ValidationError for both/neither/mismatched', () {
      Result<Translation, ValidationError> make(
              {StableId? w, StableId? l, required bool unknown}) =>
          Translation.create(
              id: id('t'),
              wordSenseId: w,
              lexemeId: l,
              senseUnknown: unknown,
              targetText: 'x',
              targetLanguageCode: vi,
              sourceRecordId: id('s'));
      expect(make(w: id('w'), l: id('l'), unknown: false).errorOrNull,
          isA<ValidationError>());
      expect(make(unknown: false).isFailure, isTrue);
      expect(make(w: id('w'), unknown: true).isFailure, isTrue);
      expect(make(l: id('l'), unknown: false).isFailure, isTrue);
      expect(make(w: id('w'), unknown: false).isSuccess, isTrue);
      expect(make(l: id('l'), unknown: true).isSuccess, isTrue);
    });

    test('default constructor throws on invalid linking', () {
      expect(
          () => Translation(
              id: id('t'),
              senseUnknown: true,
              targetText: 'x',
              targetLanguageCode: vi,
              sourceRecordId: id('s')),
          throwsArgumentError);
    });
  });

  group('LanguageStrategyRegistry (Req 20.3)', () {
    test('unregistered language falls back to DefaultUnicodeStrategy', () {
      final reg = LanguageStrategyRegistry();
      expect(reg.isRegistered(en), isFalse);
      expect(reg.forLanguage(en), isA<DefaultUnicodeStrategy>());
    });

    test('registered strategy is used; others still fall back', () {
      final reg = LanguageStrategyRegistry();
      final custom = _UpperStrategy();
      reg.register(vi, custom);
      expect(reg.isRegistered(vi), isTrue);
      expect(reg.forLanguage(vi), same(custom));
      expect(reg.forLanguage(en), isA<DefaultUnicodeStrategy>());
      // Lookup is by canonical code.
      expect(reg.forLanguage(LanguageCode('VI')), same(custom));
    });

    test('custom fallback is honored and register replaces', () {
      final fb = _UpperStrategy();
      final reg = LanguageStrategyRegistry(fallback: fb);
      expect(reg.forLanguage(en), same(fb));
      final other = _UpperStrategy();
      reg.register(en, fb);
      reg.register(en, other);
      expect(reg.forLanguage(en), same(other));
    });

    test('DefaultUnicodeStrategy tokenizes with offsets and normalizes', () {
      const s = DefaultUnicodeStrategy();
      final toks = s.tokenize("Don't stop, well-known!");
      expect(toks.map((t) => t.text), ["Don't", 'stop', 'well-known']);
      for (final t in toks) {
        expect("Don't stop, well-known!".substring(t.start, t.end), t.text);
      }
      expect(s.tokenize(''), isEmpty);
      expect(s.normalize('  Hello   WORLD '), 'hello world');
    });
  });

  group('Result (Req 18.1)', () {
    const Result<int, ValidationError> ok = Success(2);
    const Result<int, ValidationError> bad = Failure(ValidationError('nope'));

    test('success accessors', () {
      expect(ok.isSuccess, isTrue);
      expect(ok.isFailure, isFalse);
      expect(ok.valueOrNull, 2);
      expect(ok.errorOrNull, isNull);
    });

    test('failure accessors', () {
      expect(bad.isFailure, isTrue);
      expect(bad.valueOrNull, isNull);
      expect(bad.errorOrNull?.code, 'validation_error');
      expect(bad.errorOrNull?.message, 'nope');
    });

    test('map and flatMap propagate failure and transform success', () {
      expect(ok.map((v) => v * 3), const Success<int, ValidationError>(6));
      expect(bad.map((v) => v * 3).errorOrNull, bad.errorOrNull);
      expect(ok.flatMap((v) => Success<String, ValidationError>('$v')).valueOrNull, '2');
      expect(
          ok
              .flatMap((v) => const Failure<int, ValidationError>(ValidationError('x')))
              .isFailure,
          isTrue);
      expect(bad.flatMap((v) => Success<int, ValidationError>(v)).isFailure, isTrue);
    });

    test('fold and getOrElse', () {
      expect(ok.fold((v) => 'v$v', (e) => 'e'), 'v2');
      expect(bad.fold((v) => 'v$v', (e) => 'e${e.message}'), 'enope');
      expect(ok.getOrElse((_) => -1), 2);
      expect(bad.getOrElse((_) => -1), -1);
    });

    test('equality', () {
      expect(const Success<int, ValidationError>(1),
          const Success<int, ValidationError>(1));
      expect(const Failure<int, ValidationError>(ValidationError('a')),
          const Failure<int, ValidationError>(ValidationError('a')));
      expect(const Success<int, ValidationError>(1) ==
              const Success<int, ValidationError>(2),
          isFalse);
    });

    test('LkpError subtypes carry stable codes', () {
      expect(const NotFoundError('m').code, 'not_found');
      expect(const CapabilityUnavailableError('ocr').message, contains('ocr'));
      expect(const ConsentRequiredError('m').code, 'consent_required');
      expect(const ValidationError('a') == const ValidationError('a'), isTrue);
      expect(const ValidationError('a') == const NotFoundError('a'), isFalse);
    });
  });
}
