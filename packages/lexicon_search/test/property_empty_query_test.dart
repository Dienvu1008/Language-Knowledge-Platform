import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:glados/glados.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart' show KnowledgeDatabase;
import 'package:lexicon_search/lexicon_search.dart';

import 'fixture.dart';

/// Whitespace characters (ASCII and common Unicode spaces).
const _spaces = [' ', '\t', '\n', '\r', '\u00A0', '\u2003', '\u3000'];

extension _EmptyQueryGen on Any {
  /// Empty or whitespace-only strings.
  Generator<String> get blankQuery =>
      list(choose(_spaces)).map((cs) => cs.join());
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

  // Feature: language-knowledge-platform, Property 17: Empty query yields empty results
  // **Validates: Requirements 5.13**
  Glados(any.blankQuery, ExploreConfig(numRuns: 150)).test(
      'empty or whitespace-only queries return no results', (query) async {
    expect(await engine.search(query), isEmpty);
    expect(
        await engine.search(query, sourceLanguage: LanguageCode('en')),
        isEmpty);
  });
}
