import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:glados/glados.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:lexicon_data/pack_testing.dart';
import 'package:lexicon_search/lexicon_search.dart';

const _rules = UserTextRules(normalize: normalizeQuery, fold: foldDiacritics);

const _pool = ['bàn', 'ban', 'bán', 'bank', 'banking', 'Bang', 'xe đạp', 'xe'];

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory tmp;
  late KnowledgeRepositories pack;

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('lkp_user_search_');
    final file = File('${tmp.path}/sample.sqlite');
    await writeSampleRelease(file);
    pack = (await KnowledgeRepositories.openReadOnly(file)).valueOrNull!;
  });
  tearDownAll(() async {
    await pack.close();
    tmp.deleteSync(recursive: true);
  });

  Future<(UserDatabase, UserDictionaryStore, UserDictionarySearchEngine)>
      open() async {
    final db = UserDatabase(NativeDatabase.memory());
    final store = UserDictionaryStore(
        db: db,
        text: _rules,
        hostLexemes: pack.lexemes,
        hostSenses: pack.wordSenses);
    return (
      db,
      store,
      UserDictionarySearchEngine(db,
          hostSenses: pack.wordSenses, hostLexemes: pack.lexemes),
    );
  }

  test('headwords, translations and definitions with filters', () async {
    final (db, store, engine) = await open();
    addTearDown(db.close);
    final e = (await store.createEntry(
            lemma: 'skibidi', languageCode: 'en', partOfSpeech: 'adj'))
        .valueOrNull!;
    final s = (await store.addSense(e.id,
            definition: 'very silly and strange', definitionLanguageCode: 'en'))
        .valueOrNull!;
    await store.addTranslation(s.id, text: 'ngớ ngẩn', targetLanguageCode: 'vi');
    // A translation on a dataset sense finds the dataset headword.
    await store.addTranslation(StableId(Sample.houseSense),
        text: 'tổ ấm', targetLanguageCode: 'vi');

    final exact = await engine.search('skibidi');
    expect(exact.first.matchKind, MatchKind.exact);
    expect(exact.first.stableId, e.id);
    expect(exact.first.gloss, 'very silly and strange');
    expect((await engine.search('skib')).first.matchKind, MatchKind.prefix);

    final tr = await engine.search('ngo ngan');
    expect(tr.single.matchedField, MatchedField.translation);
    expect(tr.single.matchKind, MatchKind.textFolded);
    expect(tr.single.headword, 'skibidi');
    final home = await engine.search('tổ ấm');
    expect(home.single.headword, 'house');
    expect(home.single.lexemeId, StableId(Sample.houseLexeme));
    expect(home.single.matchKind, MatchKind.text);

    final def = await engine.search('silly strange');
    expect(def.single.matchedField, MatchedField.definition);
    expect(def.single.stableId, s.id);

    expect(await engine.search('skibidi', sourceLanguage: LanguageCode('vi')),
        isEmpty);
    expect(await engine.search('skibidi', targetLanguage: LanguageCode('de')),
        isEmpty);
    expect(
        await engine.search('skibidi', targetLanguage: LanguageCode('vi')),
        hasLength(1));
    expect(await engine.autocomplete('ski'), ['skibidi']);
    expect(await engine.search('   '), isEmpty);
  });

  test('user results rank first within the same kind and field', () async {
    final (db, store, engine) = await open();
    addTearDown(db.close);
    final mine = (await store.createEntry(
            lemma: 'house', languageCode: 'en', partOfSpeech: 'verb'))
        .valueOrNull!;
    final merged = MultiPackSearchEngine(
        [KnowledgeSearchEngine(pack.database), engine],
        languages: [pack.languagesForTest, null],
        preferred: 1);
    final results = await merged.search('house');
    expect(results.first.stableId, mine.id);
    expect(results[1].stableId, StableId(Sample.houseLexeme));
    expect(results[1].matchKind, MatchKind.exact);
    // Without a preferred engine both exact matches order by id.
    final plain = MultiPackSearchEngine(
        [KnowledgeSearchEngine(pack.database), engine]);
    expect((await plain.search('house')).first.stableId,
        StableId(Sample.houseLexeme));
  });

  // Feature: user-dictionary, Property UD3: Search
  // **Validates: Requirements 4.1, 4.2**
  Glados2(any.list(any.intInRange(0, _pool.length - 1)),
          any.intInRange(0, _pool.length - 1), ExploreConfig(numRuns: 100))
      .test('every matching user headword is found with its match kind',
          (picks, queryPick) async {
    final (db, store, engine) = await open();
    try {
      final entries = [
        for (final p in picks.take(12))
          (await store.createEntry(
                  lemma: _pool[p], languageCode: 'en', partOfSpeech: 'noun'))
              .valueOrNull!,
      ];
      final full = _pool[queryPick];
      // Query the whole lemma or its first letters.
      final query =
          full.length > 2 && queryPick.isEven ? full.substring(0, 2) : full;
      final q = normalizeQuery(query);
      final qFold = foldDiacritics(q);
      final results = await engine.search(query, limit: 100);
      final byId = {for (final r in results) r.stableId: r};
      for (final e in entries) {
        final fold = foldDiacritics(e.lemma);
        MatchKind? want;
        if (fold == qFold) {
          want = e.lemma.toLowerCase() == q.toLowerCase()
              ? MatchKind.exact
              : MatchKind.exactFolded;
        } else if (fold.startsWith(qFold)) {
          want = e.lemma.toLowerCase().startsWith(q.toLowerCase())
              ? MatchKind.prefix
              : MatchKind.prefixFolded;
        }
        final got = byId[e.id];
        if (want == null) {
          expect(got?.matchedField == MatchedField.headword, isFalse,
              reason: '${e.lemma} for "$query"');
        } else {
          expect(got?.matchKind, want, reason: '${e.lemma} for "$query"');
        }
      }
      // Merged with the pack: within one kind and field, user first.
      final merged = MultiPackSearchEngine(
          [KnowledgeSearchEngine(pack.database), engine],
          preferred: 1);
      final all = await merged.search(query, limit: 100);
      for (var i = 1; i < all.length; i++) {
        final a = all[i - 1], b = all[i];
        if (a.matchKind == b.matchKind && a.matchedField == b.matchedField) {
          final aUser = UserContentIds.isUserContent(a.lexemeId);
          final bUser = UserContentIds.isUserContent(b.lexemeId);
          expect(!aUser && bUser, isFalse, reason: '$a before $b');
        }
      }
    } finally {
      await db.close();
    }
  });
}

extension on KnowledgeRepositories {
  Set<LanguageCode> get languagesForTest =>
      {LanguageCode('en'), LanguageCode('vi')};
}
