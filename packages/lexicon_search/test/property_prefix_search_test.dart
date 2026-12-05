import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:glados/glados.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart' show KnowledgeDatabase;
import 'package:lexicon_search/lexicon_search.dart';

import 'package:lexicon_search/src/text_folding.dart';

import 'fixture.dart';

/// Characters drawn from the fixture headwords (run, runner, run away, mèo),
/// in mixed case and with/without diacritics, so many prefixes really match.
const _alphabet = [
  'r', 'u', 'n', 'e', 'a', 'w', 'y', 'm', 'o', 'è', ' ', //
  'R', 'U', 'N', 'M', 'È', 'x', 'z',
];

extension _PrefixGen on Any {
  Generator<String> get prefix =>
      nonEmptyList(choose(_alphabet)).map((cs) => cs.join());
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late KnowledgeDatabase db;
  late SearchEngine engine;

  setUpAll(() async {
    db = await buildFixtureDatabase();
    engine = KnowledgeSearchEngine(db);
  });
  tearDownAll(() => db.close());

  // Feature: language-knowledge-platform, Property 13: Prefix search returns only matching prefixes
  // **Validates: Requirements 5.2**
  Glados(any.prefix, ExploreConfig(numRuns: 150)).test(
      'every autocomplete suggestion starts with the (case-normalized) prefix',
      (prefix) async {
    final expected = foldDiacritics(normalizeQuery(prefix));
    final suggestions = await engine.autocomplete(prefix);
    for (final headword in suggestions) {
      expect(foldDiacritics(headword).startsWith(expected), isTrue,
          reason: '"$headword" does not start with "$prefix"');
    }
    // Same property with a source-language filter.
    final en = await engine.autocomplete(prefix,
        sourceLanguage: LanguageCode('en'));
    for (final headword in en) {
      expect(foldDiacritics(headword).startsWith(expected), isTrue);
    }
  });
}
