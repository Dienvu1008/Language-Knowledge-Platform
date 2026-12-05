import 'package:lexicon_core/lexicon_core.dart';
import 'package:test/test.dart';

void main() {
  final id = StableId('t1');
  final sense = StableId('s1');
  final lex = StableId('l1');
  final src = StableId('src1');
  final vi = LanguageCode('vi');

  group('Translation invariant', () {
    test('sense link sets senseUnknown false', () {
      final t = Translation(
          id: id,
          wordSenseId: sense,
          senseUnknown: false,
          targetText: 'xin chào',
          targetLanguageCode: vi,
          sourceRecordId: src);
      expect(t.lexemeId, isNull);
      expect(t.senseUnknown, isFalse);
    });

    test('lexeme link sets senseUnknown true', () {
      final t = Translation.forLexeme(
          id: id,
          lexemeId: lex,
          targetText: 'chào',
          targetLanguageCode: vi,
          sourceRecordId: src);
      expect(t.wordSenseId, isNull);
      expect(t.senseUnknown, isTrue);
    });

    test('both, neither, or mismatched senseUnknown are rejected', () {
      Result<Translation, ValidationError> make(
              StableId? s, StableId? l, bool unknown) =>
          Translation.create(
              id: id,
              wordSenseId: s,
              lexemeId: l,
              senseUnknown: unknown,
              targetText: 'x',
              targetLanguageCode: vi,
              sourceRecordId: src);
      expect(make(sense, lex, false).isFailure, isTrue);
      expect(make(null, null, true).isFailure, isTrue);
      expect(make(sense, null, true).isFailure, isTrue);
      expect(make(null, lex, false).isFailure, isTrue);
      expect(make(null, lex, true).isSuccess, isTrue);
    });
  });

  group('ProvenanceRecord', () {
    ProvenanceRecord build(ContentOrigin o, VerificationStatus v) =>
        ProvenanceRecord(
            sourceName: 'kaikki',
            licenseId: 'CC-BY-SA-4.0',
            attributionText: 'Wiktionary contributors',
            languageCode: vi,
            importTimestamp: DateTime.utc(2024),
            datasetVersion: '1',
            verificationStatus: v,
            contentOrigin: o);

    test('AI-generated cannot be constructed human-verified', () {
      expect(() => build(ContentOrigin.aiGenerated, VerificationStatus.humanVerified),
          throwsArgumentError);
      expect(build(ContentOrigin.aiGenerated, VerificationStatus.unverified)
          .verificationStatus, VerificationStatus.unverified);
    });

    test('imported may be human-verified; AI can be verified by reviewer', () {
      expect(build(ContentOrigin.imported, VerificationStatus.humanVerified),
          isNotNull);
      final v = build(ContentOrigin.aiGenerated, VerificationStatus.unverified)
          .markHumanVerified();
      expect(v.verificationStatus, VerificationStatus.humanVerified);
    });
  });

  test('Lexeme media is optional and defaults empty', () {
    final l = Lexeme(
        id: lex,
        lemma: 'run',
        languageCode: LanguageCode('en'),
        partOfSpeech: 'verb',
        sourceRecordId: src);
    expect(l.media, isEmpty);
  });
}
