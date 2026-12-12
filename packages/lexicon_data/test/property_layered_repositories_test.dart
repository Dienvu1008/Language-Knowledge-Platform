@Timeout(Duration(minutes: 10))
library;

import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:glados/glados.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:lexicon_data/pack_testing.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

const _rules = UserTextRules(normalize: _same, fold: _lower);
String _same(String s) => s.trim();
String _lower(String s) => s.toLowerCase();

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  // Feature: user-dictionary, Property UD1: Layered reads
  // **Validates: Requirements 3.1, 3.2, 3.3**
  Glados(any.int, ExploreConfig(numRuns: 100)).test(
      'layered reads are the pack reads followed by the user rows',
      (seed) async {
    final rnd = Random(seed);
    final dir = Directory.systemTemp.createTempSync('lkp_ud1_');
    final file = File('${dir.path}/release.sqlite');
    final udb = UserDatabase(NativeDatabase.memory());
    KnowledgeRepositories? pack;
    try {
      final release = await writeRandomRelease(file, seed, tiers: false);
      pack = (await KnowledgeRepositories.openReadOnly(file)).valueOrNull!;
      final raw = sqlite.sqlite3.open(file.path, mode: sqlite.OpenMode.readOnly);
      final lexemeIds = [
        for (final r in raw.select('SELECT stable_id FROM lexeme ORDER BY 1'))
          StableId(r.columnAt(0) as String),
      ];
      final senseIds = [
        for (final r
            in raw.select('SELECT stable_id FROM word_sense ORDER BY 1'))
          StableId(r.columnAt(0) as String),
      ];
      raw.dispose();

      final store = UserDictionaryStore(
          db: udb,
          text: _rules,
          hostLexemes: pack.lexemes,
          hostSenses: pack.wordSenses);
      final layered = LayeredRepositories(
        user: store,
        lexemes: pack.lexemes,
        wordSenses: pack.wordSenses,
        translations: pack.translations,
        pronunciations: pack.pronunciations,
        examples: pack.examples,
        wordRelations: pack.wordRelations,
      );

      // Random User_Content: entries with lemmas from the pool, senses on
      // pack lexemes and user entries, translations on pack senses.
      final userSensesOf = <StableId, List<StableId>>{};
      final userTranslationsOf = <StableId, List<StableId>>{};
      final userEntries = <Lexeme>[];
      final steps = rnd.nextInt(12);
      for (var i = 0; i < steps; i++) {
        switch (rnd.nextInt(3)) {
          case 0:
            userEntries.add((await store.createEntry(
                    lemma: release.lemmas[rnd.nextInt(release.lemmas.length)],
                    languageCode: 'en',
                    partOfSpeech: 'noun'))
                .valueOrNull!);
          case 1 when lexemeIds.isNotEmpty:
            final host = lexemeIds[rnd.nextInt(lexemeIds.length)];
            final s = (await store.addSense(host,
                    definition: 'mine $i', definitionLanguageCode: 'en'))
                .valueOrNull!;
            userSensesOf.putIfAbsent(host, () => []).add(s.id);
          case 2 when senseIds.isNotEmpty:
            final host = senseIds[rnd.nextInt(senseIds.length)];
            final t = (await store.addTranslation(host,
                    text: 'dịch $i', targetLanguageCode: 'vi'))
                .valueOrNull!;
            userTranslationsOf.putIfAbsent(host, () => []).add(t.id);
        }
      }

      for (final id in lexemeIds) {
        final packSenses = await pack.wordSenses.getByLexeme(id);
        final senses = await layered.wordSenses.getByLexeme(id);
        expect([for (final s in senses) s.id],
            [for (final s in packSenses) s.id, ...?userSensesOf[id]]);
        expect([for (final s in senses) s.senseOrder].sublist(packSenses.length),
            [
              for (var i = 0; i < (userSensesOf[id]?.length ?? 0); i++)
                packSenses.length + i,
            ]);
        expect((await layered.lexemes.getById(id))?.lemma,
            (await pack.lexemes.getById(id))?.lemma);
        expect([for (final f in await layered.lexemes.getForms(id)) f.id],
            [for (final f in await pack.lexemes.getForms(id)) f.id]);
        expect([for (final e in await layered.examples.getByLexeme(id)) e.id],
            [for (final e in await pack.examples.getByLexeme(id)) e.id]);
        expect(
            [for (final p in await layered.pronunciations.getByLexeme(id)) p.id],
            [for (final p in await pack.pronunciations.getByLexeme(id)) p.id]);
        expect(
            [for (final r in await layered.wordRelations.getFromLexeme(id)) r.id],
            [for (final r in await pack.wordRelations.getFromLexeme(id)) r.id]);
      }
      for (final id in senseIds) {
        expect(
            [for (final t in await layered.translations.getByWordSense(id)) t.id],
            [
              for (final t in await pack.translations.getByWordSense(id)) t.id,
              ...?userTranslationsOf[id],
            ]);
        expect((await layered.wordSenses.getById(id))?.definitionText,
            (await pack.wordSenses.getById(id))?.definitionText);
      }
      for (final lemma in {...release.lemmas}) {
        expect(
            [for (final l in await layered.lexemes.findByLemma(lemma)) l.id],
            [
              for (final e in userEntries..sort((a, b) => a.id.compareTo(b.id)))
                if (e.lemma == lemma) e.id,
              for (final l in await pack.lexemes.findByLemma(lemma)) l.id,
            ]);
      }
      for (final e in userEntries) {
        expect((await layered.lexemes.getById(e.id))!.lemma, e.lemma);
        final src = await layered.lexemes.getSourceRecord(e.sourceRecordId);
        expect(src!.provenance.contentOrigin, ContentOrigin.userCreated);
      }
    } finally {
      await pack?.close();
      await udb.close();
      dir.deleteSync(recursive: true);
    }
  });
}
