@Timeout(Duration(minutes: 5))
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:glados/glados.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';

const _rules = UserTextRules(normalize: _id, fold: _lower);
String _id(String s) => s.trim();
String _lower(String s) => s.toLowerCase();

/// In-memory model of the user dictionary.
final class _Model {
  final entries = <String, String>{}; // id -> lemma, in creation order
  final senses = <String, List<String>>{}; // entry id -> sense ids in order
  final translations = <String, List<String>>{}; // sense id -> ids
  final saved = <String, String>{}; // saved item id -> sense id
  final deletedSenses = <String>{};

  List<String> get allSenses => [for (final s in senses.values) ...s];

  void dropSense(String s) {
    for (final l in senses.values) {
      l.remove(s);
    }
    translations.remove(s);
    deletedSenses.add(s);
  }
}

Future<void> _apply(UserDictionaryStore store, UserDatabase db, _Model m,
    List<int> ops) async {
  var saves = 0;
  T pick<T>(List<T> xs, int r) => xs[r % xs.length];
  for (final r in ops) {
    switch (r % 8) {
      case 0:
        final e = (await store.createEntry(
                lemma: 'w${r % 10}', languageCode: 'en', partOfSpeech: 'noun'))
            .valueOrNull!;
        m.entries[e.id.value] = e.lemma;
        m.senses[e.id.value] = [];
      case 1 when m.entries.isNotEmpty:
        final e = pick(m.entries.keys.toList(), r);
        final s = (await store.addSense(StableId(e),
                definition: 'd$r', definitionLanguageCode: 'en'))
            .valueOrNull!;
        m.senses[e]!.add(s.id.value);
        m.translations[s.id.value] = [];
      case 2 when m.allSenses.isNotEmpty:
        final s = pick(m.allSenses, r);
        final t = (await store.addTranslation(StableId(s),
                text: 't$r', targetLanguageCode: 'vi'))
            .valueOrNull!;
        m.translations[s]!.add(t.id.value);
      case 3 when m.allSenses.isNotEmpty:
        final s = pick(m.allSenses, r);
        final index = r % 3;
        await store.moveSense(StableId(s), index);
        final list = m.senses.values.firstWhere((l) => l.contains(s))
          ..remove(s);
        list.insert(index.clamp(0, list.length), s);
      case 4 when m.allSenses.isNotEmpty:
        final s = pick(m.allSenses, r);
        await store.deleteSense(StableId(s));
        m.dropSense(s);
      case 5 when m.entries.isNotEmpty:
        final e = pick(m.entries.keys.toList(), r);
        await store.deleteEntry(StableId(e));
        for (final s in [...m.senses[e]!]) {
          m.dropSense(s);
        }
        m.entries.remove(e);
        m.senses.remove(e);
      case 6 when m.entries.isNotEmpty:
        final e = pick(m.entries.keys.toList(), r);
        await store.updateEntry(StableId(e), lemma: 'v${r % 10}');
        m.entries[e] = 'v${r % 10}';
      case 7 when m.allSenses.isNotEmpty:
        final s = pick(m.allSenses, r);
        if (m.saved.containsValue(s)) break;
        final item = 'item${saves++}';
        await db.customStatement(
            'INSERT INTO saved_vocabulary_items VALUES (?, ?, ?, ?, 0, 0, 0)',
            [item, s, 'h', 'd']);
        m.saved[item] = s;
    }
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  // Feature: user-dictionary, Property UD2: Write round trip
  // **Validates: Requirements 1.1, 1.2, 1.3, 1.4, 1.5**
  Glados(any.list(any.intInRange(0, 1000)), ExploreConfig(numRuns: 100)).test(
      'after random writes the reads return what the model holds', (ops) async {
    final db = UserDatabase(NativeDatabase.memory());
    try {
      final store = UserDictionaryStore(db: db, text: _rules);
      final m = _Model();
      await _apply(store, db, m, ops);

      final listed = await store.listEntries();
      final expected = m.entries.entries.toList()
        ..sort((a, b) {
          final c = a.value.compareTo(b.value);
          return c != 0 ? c : a.key.compareTo(b.key);
        });
      expect([for (final l in listed) l.id.value],
          [for (final e in expected) e.key]);
      expect([for (final l in listed) l.lemma],
          [for (final e in expected) e.value]);
      for (final e in m.entries.keys) {
        final senses = await store.senses.getByLexeme(StableId(e));
        expect([for (final s in senses) s.id.value], m.senses[e]);
        expect([for (final s in senses) s.senseOrder],
            List.generate(senses.length, (i) => i));
        for (final s in senses) {
          final ts = await store.translations.getByWordSense(s.id);
          expect([for (final t in ts) t.id.value], m.translations[s.id.value]);
        }
      }
      for (final s in m.deletedSenses) {
        expect(await store.senses.getById(StableId(s)), isNull);
        expect(await store.translations.getByWordSense(StableId(s)), isEmpty);
      }
    } finally {
      await db.close();
    }
  });

  // Feature: user-dictionary, Property UD4: Learning data survives
  // **Validates: Requirements 5.3**
  Glados(any.list(any.intInRange(0, 1000)), ExploreConfig(numRuns: 100)).test(
      'deleting user content never deletes saved items, only orphans them',
      (ops) async {
    final db = UserDatabase(NativeDatabase.memory());
    try {
      final store = UserDictionaryStore(db: db, text: _rules);
      final m = _Model();
      await _apply(store, db, m, ops);
      final rows = await db
          .customSelect('SELECT id, word_sense_stable_id, is_orphaned, '
              'definition_snapshot FROM saved_vocabulary_items')
          .get();
      expect({for (final r in rows) r.read<String>('id')}, m.saved.keys.toSet());
      for (final r in rows) {
        final sense = r.read<String>('word_sense_stable_id');
        expect(r.read<bool>('is_orphaned'), m.deletedSenses.contains(sense),
            reason: sense);
        expect(r.read<String>('definition_snapshot'), 'd');
      }
    } finally {
      await db.close();
    }
  });
}
