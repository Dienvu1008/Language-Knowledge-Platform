
import 'package:glados/glados.dart';
import 'package:lexicon_core/lexicon_core.dart';

// Feature: language-knowledge-platform, Property 1: Lexeme-WordSense ownership cardinality
//
// Ownership is modelled by `WordSense.lexemeId` (a Lexeme holds no sense
// list). For any set of Lexemes each given an arbitrary number of senses
// (including zero), the senses owned by a Lexeme (those referencing its id,
// ordered by `senseOrder`) are exactly the senses it was given, and every
// sense is owned by exactly one Lexeme.
//
// **Validates: Requirements 1.2**

final _en = LanguageCode('en');
final _source = StableId('source-1');

Lexeme _lexeme(int i) => Lexeme(
      id: StableId('lexeme-$i'),
      lemma: 'lemma$i',
      languageCode: _en,
      partOfSpeech: 'noun',
      sourceRecordId: _source,
    );

WordSense _sense(int lexemeIndex, int order) => WordSense(
      id: StableId('sense-$lexemeIndex-$order'),
      lexemeId: StableId('lexeme-$lexemeIndex'),
      definitionText: 'definition $lexemeIndex/$order',
      definitionLanguageCode: _en,
      senseOrder: order,
      sourceRecordId: _source,
    );

void main() {
  Glados2(
    any.listWithLengthInRange(0, 8, any.intInRange(0, 6)),
    any.int,
    ExploreConfig(numRuns: 100),
  ).test(
    'each Lexeme owns exactly the WordSenses it was given, including none',
    (senseCounts, shuffleSeed) {
      final lexemes = [
        for (var i = 0; i < senseCounts.length; i++) _lexeme(i),
      ];
      final given = <StableId, List<WordSense>>{
        for (var i = 0; i < senseCounts.length; i++)
          lexemes[i].id: [
            for (var j = 0; j < senseCounts[i]; j++) _sense(i, j),
          ],
      };

      // Flat store in arbitrary order, as a repository might return it.
      final store = [for (final senses in given.values) ...senses]
        ..shuffle(Random(shuffleSeed));

      for (final lexeme in lexemes) {
        final owned = store.where((s) => s.lexemeId == lexeme.id).toList()
          ..sort((a, b) => a.senseOrder.compareTo(b.senseOrder));
        final expected = given[lexeme.id]!;
        expect(owned.map((s) => s.id).toList(),
            expected.map((s) => s.id).toList());
        expect(owned.length, senseCounts[lexemes.indexOf(lexeme)]);
      }

      // Each sense is owned by exactly one Lexeme.
      for (final sense in store) {
        expect(lexemes.where((l) => l.id == sense.lexemeId).length, 1);
      }
    },
  );
}
