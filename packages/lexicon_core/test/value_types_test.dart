import 'package:glados/glados.dart';
import 'package:lexicon_core/lexicon_core.dart';

void main() {
  group('LanguageCode', () {
    test('accepts and canonicalizes valid tags', () {
      expect(LanguageCode('EN').tag, 'en');
      expect(LanguageCode('vi').tag, 'vi');
      expect(LanguageCode('zh-hant-tw').tag, 'zh-Hant-TW');
      expect(LanguageCode('es-419').tag, 'es-419');
      expect(LanguageCode('de-CH-1901').tag, 'de-CH-1901');
      expect(LanguageCode('en-a-bbb-x-private').tag, 'en-a-bbb-x-private');
    });

    test('rejects malformed tags', () {
      for (final bad in ['', 'e', 'en_US', 'en-', '-en', 'english1', 'en-US-', 'en-x', 'en-a', '12']) {
        expect(LanguageCode.parse(bad).isFailure, isTrue, reason: bad);
      }
    });

    test('equality is by canonical tag', () {
      expect(LanguageCode('EN-us'), LanguageCode('en-US'));
    });
  });

  group('StableId', () {
    test('rejects empty and whitespace values', () {
      expect(StableId.parse('').isFailure, isTrue);
      expect(StableId.parse('a b').isFailure, isTrue);
      expect(StableId.parse('lex:abc-1').valueOrNull, StableId('lex:abc-1'));
    });
  });

  group('Result', () {
    test('map, flatMap, fold', () {
      const Result<int, LkpError> ok = Result.success(2);
      const Result<int, LkpError> bad = Result.failure(NotFoundError('x'));
      expect(ok.map((v) => v + 1), const Result<int, LkpError>.success(3));
      expect(bad.map((v) => v + 1).errorOrNull?.code, 'not_found');
      expect(ok.fold((v) => 'v$v', (e) => e.code), 'v2');
      expect(bad.flatMap((v) => Result<int, LkpError>.success(v)).isFailure, isTrue);
    });
  });

  group('LkpError', () {
    test('every variant carries non-empty code and message', () {
      final errors = <LkpError>[
        const ValidationError('m'),
        const NotFoundError('m'),
        const CapabilityUnavailableError('ai'),
        const MigrationFailedError('m'),
        const DatabaseOpenError('m'),
        const ImportLicenseError('m'),
        const AiSchemaValidationError('m'),
        const ConsentRequiredError('m'),
        const ProviderUnavailableError('m'),
      ];
      for (final e in errors) {
        expect(e.code, isNotEmpty);
        expect(e.message, isNotEmpty);
      }
      expect(errors.map((e) => e.code).toSet().length, errors.length);
    });
  });

  group('LkpLogger redaction', () {
    test('raw strings never reach the sink', () {
      final logger = InMemoryLogger();
      logger.log(LogEvent(LogLevel.info, 'note_saved', context: {
        'note': 'my secret note',
        'provider': const SafeText('native'),
        'count': 3,
        'obj': Object(),
      }));
      final ctx = logger.events.single.context;
      expect(ctx['note'], isA<Redacted>());
      expect(ctx['provider'], isA<SafeText>());
      expect(ctx['count'], 3);
      expect(logger.events.single.toString(), isNot(contains('secret')));
    });
  });

  group('properties', () {
    // Feature: language-knowledge-platform, value types: parse is idempotent
    Glados(any.list(any.intInRange(0, 128))).test(
        'LanguageCode canonical form re-parses to itself', (codes) {
      final s = String.fromCharCodes(codes);
      final r = LanguageCode.parse('en-$s');
      final v = r.valueOrNull;
      if (v != null) expect(LanguageCode.parse(v.tag).valueOrNull, v);
    });
  });
}
