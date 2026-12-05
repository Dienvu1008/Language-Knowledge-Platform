import 'package:glados/glados.dart';
import 'package:lexicon_core/lexicon_core.dart';

/// Models the linking rule of Requirements 1.4 and 1.5: a source that
/// identifies the WordSense links to it; otherwise the Translation links to
/// the Lexeme and the sense is marked unknown.
Translation link({
  required String id,
  required String lexemeId,
  required String? senseId,
  required String text,
}) {
  final vi = LanguageCode('vi');
  final src = StableId('src');
  return senseId != null
      ? Translation.forSense(
          id: StableId(id),
          wordSenseId: StableId(senseId),
          targetText: text,
          targetLanguageCode: vi,
          sourceRecordId: src)
      : Translation.forLexeme(
          id: StableId(id),
          lexemeId: StableId(lexemeId),
          targetText: text,
          targetLanguageCode: vi,
          sourceRecordId: src);
}

void main() {
  final config = ExploreConfig(numRuns: 100);

  // Feature: language-knowledge-platform, Property 2: Translation linking follows sense knowledge
  // **Validates: Requirements 1.4, 1.5**
  Glados3<String, String, String>(
    any.nonEmptyLetterOrDigits,
    any.nonEmptyLetterOrDigits,
    any.nonEmptyLetterOrDigits,
    config,
  ).test('source identifies the WordSense: links to sense, senseUnknown false',
      (id, lexemeId, senseId) {
    final t = link(id: id, lexemeId: lexemeId, senseId: senseId, text: 'x$id');
    expect(t.wordSenseId, StableId(senseId));
    expect(t.lexemeId, isNull);
    expect(t.senseUnknown, isFalse);
  });

  // Feature: language-knowledge-platform, Property 2: Translation linking follows sense knowledge
  // **Validates: Requirements 1.4, 1.5**
  Glados2<String, String>(
    any.nonEmptyLetterOrDigits,
    any.nonEmptyLetterOrDigits,
    config,
  ).test('source omits the WordSense: links to Lexeme, senseUnknown true',
      (id, lexemeId) {
    final t = link(id: id, lexemeId: lexemeId, senseId: null, text: 'x$id');
    expect(t.lexemeId, StableId(lexemeId));
    expect(t.wordSenseId, isNull);
    expect(t.senseUnknown, isTrue);
  });

  // Feature: language-knowledge-platform, Property 2: Translation linking follows sense knowledge
  // **Validates: Requirements 1.4, 1.5**
  Glados3<String, String, String>(
    any.nonEmptyLetterOrDigits,
    any.nonEmptyLetterOrDigits,
    any.nonEmptyLetterOrDigits,
    config,
  ).test('exactly one link is non-null and senseUnknown mirrors the lexeme link',
      (id, lexemeId, senseId) {
    for (final sense in <String?>[senseId, null]) {
      final t = link(id: id, lexemeId: lexemeId, senseId: sense, text: 'x$id');
      final nonNull = [t.wordSenseId, t.lexemeId].where((e) => e != null);
      expect(nonNull.length, 1);
      expect(t.senseUnknown, t.lexemeId != null);
      // Storage round trip through the validating factory preserves the shape.
      final rebuilt = Translation.create(
        id: t.id,
        wordSenseId: t.wordSenseId,
        lexemeId: t.lexemeId,
        senseUnknown: t.senseUnknown,
        targetText: t.targetText,
        targetLanguageCode: t.targetLanguageCode,
        sourceRecordId: t.sourceRecordId,
      );
      expect(rebuilt.isSuccess, isTrue);
    }
  });
}
