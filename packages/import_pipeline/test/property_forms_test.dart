@Timeout(Duration(minutes: 10))
library;

import 'dart:convert';
import 'dart:io';

import 'package:glados/glados.dart';
import 'package:import_pipeline/import_pipeline.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart' show KnowledgeRepositories;
import 'package:sqlite3/sqlite3.dart' as sqlite;

const _lemmas = ['run', 'Run', 'house', 'cat', 'go', 'blue'];
const _formWords = ['ran', 'runs', 'houses', 'cats', 'went', 'bluer', 'Cats'];
const _tags = ['plural', 'past', 'dialectal', 'archaic', 'comparative'];

void main() {
  // Feature: vocabulary-selection, Property VS4: Forms resolve to their lemma
  // **Validates: Requirements 4.1, 4.5, 4.6**
  Glados(any.list(any.intInRange(0, 1 << 20)), ExploreConfig(numRuns: 100))
      .test(
          'every form-of link resolves through findByForm to its target '
          'lexemes, no form equals its lemma, forms are unique per lexeme',
          (raw) async {
    final picks = raw.take(12).toList();
    final entries = <Map<String, Object?>>[];
    // (form text, target lemma, tags) of each generated form-of entry.
    final links = <(String, String, List<String>)>[];
    for (final (i, p) in picks.indexed) {
      if (p % 3 == 0) {
        final lemma = _lemmas[p % _lemmas.length];
        entries.add({
          'word': lemma,
          'pos': i.isEven ? 'noun' : 'verb',
          'lang_code': 'en',
          'forms': [
            for (var k = 0; k < p % 4; k++)
              {'form': _formWords[(p >> k) % _formWords.length], 'tags': ['plural']},
            {'form': lemma, 'tags': ['canonical']},
          ],
          'senses': [
            {'glosses': ['sense $i']}
          ],
        });
      } else {
        final word = _formWords[p % _formWords.length];
        final target = _lemmas[(p >> 3) % _lemmas.length];
        final tags = [_tags[(p >> 6) % _tags.length]];
        entries.add({
          'word': word,
          'pos': 'noun',
          'lang_code': 'en',
          'senses': [
            {
              'glosses': ['form of $target'],
              'tags': ['form-of', ...tags],
              'form_of': [
                {'word': target}
              ],
            }
          ],
        });
        links.add((word, target, tags));
      }
    }
    if (entries.isEmpty) return;

    final dir = Directory.systemTemp.createTempSync('vs4_');
    try {
      final dump = File('${dir.path}/d.jsonl')
        ..writeAsStringSync(entries.map(jsonEncode).join('\n'));
      PublishResult? published;
      await ImportPipeline(
        licenseManifest: kaikkiLicenseManifest,
        stages: standardStages(
            publish: publishStage(
                PublishConfig(
                    outputDirectory: Directory('${dir.path}/out'),
                    version: 'v',
                    publishedAt: DateTime.utc(2026)),
                onPublished: (p) => published = p)),
      ).run(adapters: [
        KaikkiAdapter(entryLanguages: {'en'})
      ], configs: {
        kaikkiSourceName: SourceConfig(
            sourceName: kaikkiSourceName,
            datasetVersion: 'd',
            languageCode: LanguageCode('en'),
            importTimestamp: DateTime.utc(2026),
            inputPath: dump.path),
      });
      final file = published!.databaseFile;
      final db = sqlite.sqlite3.open(file.path, mode: sqlite.OpenMode.readOnly);
      final repos =
          (await KnowledgeRepositories.openReadOnly(file)).valueOrNull!;
      try {
        final lemmaOf = {
          for (final r in db.select('SELECT stable_id, lemma FROM lexeme'))
            r.columnAt(0) as String: r.columnAt(1) as String,
        };
        // No form equals its lexeme's lemma; one row per (lexeme, text).
        final seen = <String>{};
        for (final r
            in db.select('SELECT lexeme_id, form_text FROM lexeme_form')) {
          expect(r.columnAt(1), isNot(lemmaOf[r.columnAt(0)]));
          expect(seen.add('${r.columnAt(0)}\u0000${r.columnAt(1)}'), isTrue);
        }
        for (final (word, target, tags) in links) {
          if (tags.any(KaikkiAdapter.skipFormOfTags.contains)) continue;
          var targets = {
            for (final e in lemmaOf.entries)
              if (e.value == target) e.key,
          };
          if (targets.isEmpty) {
            targets = {
              for (final e in lemmaOf.entries)
                if (e.value.toLowerCase() == target.toLowerCase()) e.key,
            };
          }
          targets.removeWhere((id) => lemmaOf[id] == word);
          final found = {
            for (final l in await repos.lexemes.findByForm(word)) l.id.value,
          };
          expect(found.containsAll(targets), isTrue,
              reason: '$word -> $target');
        }
      } finally {
        db.dispose();
        await repos.close();
      }
    } finally {
      dir.deleteSync(recursive: true);
    }
  });
}
