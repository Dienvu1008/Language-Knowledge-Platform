import 'package:glados/glados.dart';
import 'package:import_pipeline/import_pipeline.dart';

/// The linker's lookup filter may only skip texts that were never added,
/// so the links do not change (german-language task 5).
void main() {
  Glados2(any.list(any.lowercaseLetters), any.list(any.lowercaseLetters),
          ExploreConfig(numRuns: 200))
      .test('every added key is found; the language is part of the key',
          (added, other) {
    final f = LemmaKeyFilter();
    for (final a in added) {
      f.add('en', a);
    }
    f.seal();
    for (final a in added) {
      expect(f.mayContain('en', a), isTrue);
    }
    expect(f.length, lessThanOrEqualTo(added.length));
    expect(f.length, {...added}.length);
    for (final o in other) {
      if (!added.contains(o)) {
        // A false positive is allowed but practically never happens.
        expect(f.mayContain('en', o), isFalse);
      }
    }
    if (added.isNotEmpty) {
      expect(f.mayContain('de', added.first), isFalse);
    }
  });
}
