import 'dart:io';

import 'package:drift/native.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:test/test.dart';

/// PM-1 Requirements 5.3, 5.4, 6.1, 6.3: linked sentences and translations
/// on format 2 releases; format 1 releases keep the MVP results.
const _base = [
  "INSERT INTO language VALUES ('en','en'),('vi','vi')",
  "INSERT INTO source_record (id, source_name, license_id, attribution_text, language_code, import_timestamp, dataset_version, verification_status, content_origin) VALUES "
      "('k','dict','CC-BY-SA-4.0','Dict','en',1,'1','unverified','imported'),"
      "('t1','tatoeba','CC-BY-2.0-FR','Tatoeba sentence #1 by ann','en',1,'1','unverified','imported'),"
      "('t2','tatoeba','CC0-1.0','Tatoeba sentence #2, CC0 1.0.','vi',1,'1','unverified','imported'),"
      "('t3','tatoeba','CC-BY-2.0-FR','Tatoeba sentence #3 by bob','en',1,'1','unverified','imported')",
  "INSERT INTO lexeme VALUES ('house','house','house','en','noun','k'),('nha','nhà','nha','vi','noun','k')",
  "INSERT INTO word_sense VALUES ('s1','house','a building','en',0,'k')",
  "INSERT INTO example_sentence VALUES ('k1','s1','house','The house stands.','en','k')",
  "INSERT INTO example_sentence VALUES ('e1',NULL,NULL,'My house is big.','en','t1'),"
      "('e2',NULL,NULL,'Nhà tôi to.','vi','t2'),('e3',NULL,NULL,'A house.','en','t3')",
];

const _format2 = [
  "INSERT INTO example_link VALUES ('e3','house',1),('e1','house',2),('e2','nha',1)",
  "INSERT INTO example_translation VALUES ('e1','e2'),('e2','e1')",
];

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('lkp_links_'));
  tearDown(() => tmp.deleteSync(recursive: true));

  Future<KnowledgeRepositories> open({required bool format2}) async {
    final file = File('${tmp.path}/k.sqlite');
    final db = KnowledgeDatabase(NativeDatabase(file));
    for (final s in [..._base, if (format2) ..._format2]) {
      await db.customStatement(s);
    }
    if (!format2) {
      await db.customStatement('DROP TABLE example_link');
      await db.customStatement('DROP TABLE example_translation');
    }
    await db.close();
    final r = await KnowledgeRepositories.openReadOnly(file);
    final repos = r.valueOrNull!;
    addTearDown(repos.close);
    return repos;
  }

  test('format 2: own examples first, then linked sentences by rank', () async {
    final repos = await open(format2: true);
    final ex = await repos.examples.getByLexeme(StableId('house'));
    expect(ex.map((e) => e.id.value), ['k1', 'e3', 'e1']);
    final linked = ex.last;
    expect(linked.lexemeId, StableId('house'));
    expect(linked.wordSenseId, isNull);
    expect(linked.sourceRecordId, StableId('t1'));
    final src = await repos.lexemes.getSourceRecord(linked.sourceRecordId);
    expect(src!.provenance.attributionText, 'Tatoeba sentence #1 by ann');
  });

  test('format 2: translations are example sentences in their language',
      () async {
    final repos = await open(format2: true);
    final t = await repos.examples.getTranslations(StableId('e1'));
    expect(t.single.text, 'Nhà tôi to.');
    expect(t.single.languageCode, LanguageCode('vi'));
    expect(t.single.lexemeId, StableId('nha'));
    expect(await repos.examples.getTranslations(StableId('e3')), isEmpty);
  });

  test('format 1: no new tables, MVP results and no error', () async {
    final repos = await open(format2: false);
    final ex = await repos.examples.getByLexeme(StableId('house'));
    expect(ex.map((e) => e.id.value), ['k1']);
    expect(await repos.examples.getTranslations(StableId('e1')), isEmpty);
  });

  test('a format 2 file keeps user_version 1', () async {
    await open(format2: true);
    final db = sqlite.sqlite3.open('${tmp.path}/k.sqlite');
    addTearDown(db.dispose);
    expect(db.select('PRAGMA user_version').first.columnAt(0), 1);
    expect(KnowledgeDatabase.formatVersion, greaterThanOrEqualTo(2));
  });
}
