@Timeout(Duration(minutes: 15))
library;

import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:glados/glados.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:lexicon_data/pack_testing.dart';
import 'package:lexicon_data/pack_tools.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

String _media(List<MediaAsset> m) =>
    [for (final a in m) '${a.id.value}/${a.mediaType}/${a.licenseId}'].join(',');

/// Every field of a read result, so that two reads compare by value.
String show(Object? x) => switch (x) {
      null => 'null',
      final List<Object?> l => '[${l.map(show).join('; ')}]',
      final Lexeme l => 'Lexeme(${l.id.value} ${l.lemma} ${l.languageCode.tag} '
          '${l.partOfSpeech} ${l.sourceRecordId.value} ${_media(l.media)})',
      final LexemeForm f => 'Form(${f.id.value} ${f.lexemeId.value} '
          '${f.formText} ${f.kind.name} ${f.sourceRecordId.value})',
      final WordSense s => 'Sense(${s.id.value} ${s.lexemeId.value} '
          '${s.definitionText} ${s.definitionLanguageCode.tag} '
          '${s.senseOrder} ${s.sourceRecordId.value} ${_media(s.media)})',
      final Translation t => 'Tr(${t.id.value} ${t.wordSenseId?.value} '
          '${t.lexemeId?.value} ${t.senseUnknown} ${t.targetText} '
          '${t.targetLanguageCode.tag} ${t.sourceRecordId.value})',
      final Pronunciation p => 'Pron(${p.id.value} ${p.lexemeId?.value} '
          '${p.lexemeFormId?.value} ${p.ipa} ${p.region} '
          '${p.sourceRecordId.value})',
      final ExampleSentence e => 'Ex(${e.id.value} ${e.wordSenseId?.value} '
          '${e.lexemeId?.value} ${e.text} ${e.languageCode.tag} '
          '${e.sourceRecordId.value})',
      final WordRelation r => 'Rel(${r.id.value} ${r.fromLexemeId.value} '
          '${r.toLexemeId.value} ${r.type.name} ${r.sourceRecordId.value})',
      final SourceRecord s => 'Src(${s.id.value} '
          '${s.provenance.sourceName} ${s.provenance.licenseId} '
          '${s.provenance.attributionText} ${s.provenance.languageCode.tag})',
      _ => '$x',
    };

String? _idOf(Object? x) => switch (x) {
      final Lexeme l => l.id.value,
      final LexemeForm f => f.id.value,
      final WordSense s => s.id.value,
      final Translation t => t.id.value,
      final Pronunciation p => p.id.value,
      final ExampleSentence e => e.id.value,
      final WordRelation r => r.id.value,
      final SourceRecord s => s.id.value,
      _ => null,
    };

/// Identifiers and texts to query, read from the release file.
final class _Probe {
  _Probe(File release, this.lemmas) {
    final db =
        sqlite.sqlite3.open(release.path, mode: sqlite.OpenMode.readOnly);
    List<StableId> ids(String sql) =>
        [for (final r in db.select(sql)) StableId(r.columnAt(0) as String)];
    try {
      lexemes = [...ids('SELECT stable_id FROM lexeme'), StableId('missing')];
      senses = ids('SELECT stable_id FROM word_sense');
      forms = ids('SELECT stable_id FROM lexeme_form');
      examples = ids('SELECT stable_id FROM example_sentence');
      sources = ids('SELECT id FROM source_record');
      formTexts = [
        for (final r in db.select('SELECT DISTINCT form_text FROM lexeme_form'))
          r.columnAt(0) as String,
      ];
      languages = [
        for (final r in db.select('SELECT DISTINCT language_code FROM lexeme'))
          LanguageCode(r.columnAt(0) as String),
      ];
    } finally {
      db.dispose();
    }
  }

  final List<String> lemmas;
  late final List<StableId> lexemes, senses, forms, examples, sources;
  late final List<String> formTexts;
  late final List<LanguageCode> languages;
}

/// Runs every repository read of [probe] against [r]. Each entry is a
/// labelled read result.
/// The middle field is the owner of a read by owner (the lexeme, sense,
/// form or example queried), null for lookups by text and source records.
Future<List<(String, String?, Object?)>> _reads(
    _Repos r, _Probe probe) async {
  final out = <(String, String?, Object?)>[];
  Future<void> add(String label, Future<Object?> read) async {
    final byText = label.startsWith('lemma ') ||
        label.startsWith('form ') ||
        label.startsWith('source ') ||
        label.startsWith('lexeme ') ||
        label.startsWith('sense ');
    out.add((label, byText ? null : label.split(' ').last, await read));
  }
  for (final id in probe.lexemes) {
    final v = id.value;
    await add('lexeme $v', r.lexemes.getById(id));
    await add('forms $v', r.lexemes.getForms(id));
    await add('senses $v', r.wordSenses.getByLexeme(id));
    await add('lexTr $v', r.translations.getByLexeme(id));
    await add('pron $v', r.pronunciations.getByLexeme(id));
    await add('examples $v', r.examples.getByLexeme(id));
    await add('rel $v', r.wordRelations.getFromLexeme(id));
    await add('rel syn $v',
        r.wordRelations.getFromLexeme(id, type: WordRelationType.synonym));
  }
  for (final id in probe.senses) {
    await add('sense ${id.value}', r.wordSenses.getById(id));
    await add('senseTr ${id.value}', r.translations.getByWordSense(id));
    await add('senseEx ${id.value}', r.examples.getByWordSense(id));
  }
  for (final id in probe.forms) {
    await add('formPron ${id.value}', r.pronunciations.getByLexemeForm(id));
  }
  for (final lemma in probe.lemmas) {
    await add('lemma $lemma', r.lexemes.findByLemma(lemma));
    for (final l in probe.languages) {
      await add('lemma $lemma ${l.tag}',
          r.lexemes.findByLemma(lemma, languageCode: l));
    }
  }
  for (final f in probe.formTexts) {
    await add('form $f', r.lexemes.findByForm(f));
  }
  for (final id in probe.examples) {
    await add('exTr ${id.value}', r.examples.getTranslations(id));
  }
  for (final id in probe.sources) {
    await add('source ${id.value}', r.lexemes.getSourceRecord(id));
  }
  return out;
}

/// Every record identifier stored in [packs].
Set<String> _idsIn(List<File> packs) {
  final out = <String>{};
  for (final p in packs) {
    final db = sqlite.sqlite3.open(p.path, mode: sqlite.OpenMode.readOnly);
    try {
      for (final t in [
        'lexeme', 'lexeme_form', 'word_sense', 'translation',
        'pronunciation', 'example_sentence', 'word_relation',
      ]) {
        for (final r in db.select('SELECT stable_id FROM $t')) {
          out.add(r.columnAt(0) as String);
        }
      }
      for (final r in db.select('SELECT id FROM source_record')) {
        out.add(r.columnAt(0) as String);
      }
    } finally {
      db.dispose();
    }
  }
  return out;
}

/// [full] with the records not in [installed] removed: lists are filtered,
/// a single record becomes null.
Object? _without(Object? full, Set<String> installed) => switch (full) {
      final List<Object?> l => [
          for (final x in l)
            if (installed.contains(_idOf(x))) x,
        ],
      null => null,
      final x => installed.contains(_idOf(x)) ? x : null,
    };

String _ids(Object? x) => switch (x) {
      final List<Object?> l => l.map(_idOf).join(','),
      _ => '${_idOf(x)}',
    };

Future<void> _withSplit(int seed,
    Future<void> Function(RandomRelease, SplitResult) body) async {
  final dir = Directory.systemTemp.createTempSync('lp45_');
  try {
    final release =
        await writeRandomRelease(File('${dir.path}/full.sqlite'), seed);
    final split = await splitRelease(SplitConfig(
      release: release.file,
      outputDirectory: Directory('${dir.path}/packs'),
      version: 'p1',
      tierAssignment: release.tierAssignment,
    ));
    expect(split.ok, isTrue);
    await body(release, split);
  } finally {
    dir.deleteSync(recursive: true);
  }
}

typedef _Repos = ({
  LexemeRepository lexemes,
  WordSenseRepository wordSenses,
  TranslationRepository translations,
  PronunciationRepository pronunciations,
  ExampleRepository examples,
  WordRelationRepository wordRelations,
});

_Repos _ofSet(KnowledgePackSet s) => (
      lexemes: s.lexemes,
      wordSenses: s.wordSenses,
      translations: s.translations,
      pronunciations: s.pronunciations,
      examples: s.examples,
      wordRelations: s.wordRelations,
    );

Future<_Repos> _single(File f, List<Future<void> Function()> close) async {
  final r = (await KnowledgeRepositories.openReadOnly(f)).valueOrNull!;
  close.add(r.close);
  return (
    lexemes: r.lexemes,
    wordSenses: r.wordSenses,
    translations: r.translations,
    pronunciations: r.pronunciations,
    examples: r.examples,
    wordRelations: r.wordRelations,
  );
}

void main() {
  // The unsplit release and the packs are separate connections.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  // Feature: language-packs, Property LP4: Pack_Set reads equal unsplit reads
  // **Validates: Requirements 4.2**
  Glados(any.int, ExploreConfig(numRuns: 100)).test(
      'every read over the full Pack_Set equals the read over the release',
      (seed) => _withSplit(seed, (release, split) async {
            final closers = <Future<void> Function()>[];
            try {
              final single = await _single(release.file, closers);
              final set = (await KnowledgePackSet.open(
                      [for (final p in split.packs.reversed) p.file]))
                  .valueOrNull!;
              closers.add(set.close);
              expect(set.packs.map((p) => p.packId),
                  split.packs.map((p) => p.info.packId));
              final probe = _Probe(release.file, release.lemmas);
              final expected = await _reads(single, probe);
              final actual = await _reads(_ofSet(set), probe);
              for (var i = 0; i < expected.length; i++) {
                expect(show(actual[i].$3), show(expected[i].$3),
                    reason: expected[i].$1);
              }
              for (final l in probe.languages) {
                final r = (await KnowledgeRepositories.openReadOnly(
                        release.file))
                    .valueOrNull!;
                closers.add(r.close);
                expect(await set.multiwordLemmas(l),
                    (await r.multiwordLemmas(l)).toSet().toList()..sort());
              }
            } finally {
              for (final c in closers) {
                await c();
              }
            }
          }));

  // Feature: language-packs, Property LP5: Partial Pack_Sets
  // **Validates: Requirements 4.2, 4.4**
  Glados(any.int, ExploreConfig(numRuns: 100)).test(
      'a partial Pack_Set returns the full reads minus the missing packs',
      (seed) => _withSplit(seed, (release, split) async {
            final rnd = Random(seed);
            final chosen = <SplitPack>[];
            for (final p in split.packs) {
              final depsIn = p.info.dependsOn.every(
                  (d) => chosen.any((c) => c.info.packId == d));
              if (depsIn && rnd.nextBool()) chosen.add(p);
            }
            if (chosen.isEmpty) chosen.add(split.packs.first);
            final files = [for (final p in chosen) p.file];
            final closers = <Future<void> Function()>[];
            try {
              final single = await _single(release.file, closers);
              final set = (await KnowledgePackSet.open(files)).valueOrNull!;
              closers.add(set.close);
              final probe = _Probe(release.file, release.lemmas);
              final installed = _idsIn(files);
              final expected = await _reads(single, probe);
              final actual = await _reads(_ofSet(set), probe);
              for (var i = 0; i < expected.length; i++) {
                final (label, owner, full) = expected[i];
                // Records read through an owner that is not installed are
                // not installed either (they live in the owner's pack).
                final want = owner != null && !installed.contains(owner)
                    ? const <Object?>[]
                    : _without(full, installed);
                // A sentence translation's derived lexeme depends on which
                // packs hold the target; compare identifiers there.
                if (label.startsWith('exTr ')) {
                  expect(_ids(actual[i].$3), _ids(want), reason: label);
                } else {
                  expect(show(actual[i].$3), show(want), reason: label);
                }
              }
            } finally {
              for (final c in closers) {
                await c();
              }
            }
          }));
}
