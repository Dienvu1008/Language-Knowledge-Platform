import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:glados/glados.dart';
import 'package:lexicon_data/lexicon_data.dart' show KnowledgeDatabase;
import 'package:lexicon_search/lexicon_search.dart';

import 'fixture.dart';

const _vocabulary = [
  'run', 'runner', 'run away', 'mèo', 'meo', 'chạy', 'chay', 'jog', 'cat',
  'flee', 'move', 'foot', 'sprint', 'one who',
];

/// Queries mixing fixture vocabulary (prefixes, typos) with random letters so
/// headword, translation, definition and fuzzy paths are all exercised.
extension _AnyQuery on Any {
  Generator<String> get searchQuery => combine3<int, int, String, String>(
        intInRange(0, _vocabulary.length),
        intInRange(0, 4),
        letters,
        (i, mode, noise) {
          final w = _vocabulary[i];
          switch (mode) {
            case 0:
              return w;
            case 1:
              return w.substring(0, (w.length + 1) ~/ 2);
            case 2:
              return noise.isEmpty ? '${w}x' : '$w${noise[0]}';
            default:
              return noise;
          }
        },
      );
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

  // Feature: language-knowledge-platform, Property 16: Search result structure completeness
  // **Validates: Requirements 5.9**
  Glados(any.searchQuery, ExploreConfig(numRuns: 120)).test(
    'every search result has entity type, matched field, stable id, '
    'headword, gloss and language code',
    (query) async {
      final results = await engine.search(query);
      for (final r in results) {
        expect(SearchEntityType.values, contains(r.entityType));
        expect(MatchedField.values, contains(r.matchedField));
        expect(r.stableId.value, isNotEmpty);
        expect(r.lexemeId.value, isNotEmpty);
        expect(r.headword, isNotEmpty);
        expect(r.gloss, isNotEmpty);
        expect(r.languageCode.tag, isNotEmpty);
      }
    },
  );

  test('fixture queries produce non-empty results to check', () async {
    expect(await engine.search('run'), isNotEmpty);
  });
}
