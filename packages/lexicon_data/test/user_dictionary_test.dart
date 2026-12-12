import 'dart:io';

import 'package:drift/native.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:lexicon_data/pack_testing.dart';
import 'package:test/test.dart';

/// Private user dictionary: store writes and reads, layered reads
/// (user-dictionary tasks 3 and 4).
const rules = UserTextRules(normalize: _normalize, fold: _fold);

String _normalize(String s) => s.trim().replaceAll(RegExp(r'\s+'), ' ');
String _fold(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[àáạảãâầấậẩẫăằắặẳẵ]'), 'a')
    .replaceAll('đ', 'd');

void main() {
  late Directory tmp;
  late KnowledgeRepositories pack;
  late UserDatabase udb;
  late UserDictionaryStore store;
  late LayeredRepositories layered;

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('lkp_user_dict_');
    final file = File('${tmp.path}/sample.sqlite');
    await writeSampleRelease(file);
    pack = (await KnowledgeRepositories.openReadOnly(file)).valueOrNull!;
  });
  tearDownAll(() async {
    await pack.close();
    tmp.deleteSync(recursive: true);
  });

  setUp(() async {
    udb = UserDatabase(NativeDatabase.memory());
    var t = 0;
    store = UserDictionaryStore(
      db: udb,
      text: rules,
      hostLexemes: pack.lexemes,
      hostSenses: pack.wordSenses,
      clock: () => DateTime.utc(2026, 12, 12, 0, 0, t++),
    );
    layered = LayeredRepositories(
      user: store,
      lexemes: pack.lexemes,
      wordSenses: pack.wordSenses,
      translations: pack.translations,
      pronunciations: pack.pronunciations,
      examples: pack.examples,
      wordRelations: pack.wordRelations,
    );
  });
  tearDown(() => udb.close());

  Future<int> count(String table) async => (await udb
          .customSelect('SELECT count(*) AS c FROM $table')
          .getSingle())
      .read<int>('c');

  group('entries', () {
    test('create returns a Lexeme with a u- id and user provenance', () async {
      final e = (await store.createEntry(
              lemma: '  skibidi  ', languageCode: 'en', partOfSpeech: 'adj'))
          .valueOrNull!;
      expect(e.id.value, startsWith('u-'));
      expect(e.lemma, 'skibidi');
      expect(e.languageCode, LanguageCode('en'));
      final src = (await layered.lexemes.getSourceRecord(e.sourceRecordId))!;
      expect(src.provenance.contentOrigin, ContentOrigin.userCreated);
      expect(src.provenance.verificationStatus, VerificationStatus.unverified);
      expect(src.provenance.attributionText, 'Added by you');
      expect(src.provenance.importTimestamp, DateTime.utc(2026, 12, 12));
    });

    test('invalid input stores nothing', () async {
      final cases = {
        'lemma': () => store.createEntry(
            lemma: '   ', languageCode: 'en', partOfSpeech: 'noun'),
        'languageCode': () => store.createEntry(
            lemma: 'x', languageCode: 'not a tag', partOfSpeech: 'noun'),
        'partOfSpeech': () => store.createEntry(
            lemma: 'x', languageCode: 'en', partOfSpeech: 'n' * 41),
      };
      for (final e in cases.entries) {
        final r = await e.value();
        expect((r.errorOrNull! as ValidationError).field, e.key);
      }
      expect(await count('user_entry'), 0);
    });

    test('update keeps the id, delete removes everything below', () async {
      final e = (await store.createEntry(
              lemma: 'a', languageCode: 'en', partOfSpeech: 'noun'))
          .valueOrNull!;
      final u = (await store.updateEntry(e.id, lemma: 'b')).valueOrNull!;
      expect(u.id, e.id);
      expect(u.lemma, 'b');
      final s = (await store.addSense(e.id,
              definition: 'first', definitionLanguageCode: 'en'))
          .valueOrNull!;
      await store.addTranslation(s.id, text: 'thứ nhất', targetLanguageCode: 'vi');
      await store.addExample(s.id, text: 'B is first.', languageCode: 'en');
      expect(await store.deleteEntry(e.id), isA<Success<void, LkpError>>());
      for (final t in ['user_entry', 'user_sense', 'user_translation', 'user_example']) {
        expect(await count(t), 0, reason: t);
      }
      expect((await store.deleteEntry(e.id)).errorOrNull, isA<NotFoundError>());
    });
  });

  group('senses', () {
    test('order, move and renumber after delete', () async {
      final e = (await store.createEntry(
              lemma: 'w', languageCode: 'en', partOfSpeech: 'noun'))
          .valueOrNull!;
      final ids = [
        for (final d in ['one', 'two', 'three'])
          (await store.addSense(e.id,
                  definition: d, definitionLanguageCode: 'en'))
              .valueOrNull!
              .id,
      ];
      await store.moveSense(ids[2], 0);
      List<String> defs(List<WordSense> s) => [for (final x in s) x.definitionText];
      var senses = await layered.wordSenses.getByLexeme(e.id);
      expect(defs(senses), ['three', 'one', 'two']);
      expect([for (final s in senses) s.senseOrder], [0, 1, 2]);
      await store.deleteSense(ids[0]);
      senses = await layered.wordSenses.getByLexeme(e.id);
      expect(defs(senses), ['three', 'two']);
      expect([for (final s in senses) s.senseOrder], [0, 1]);
    });

    test('a sense on a dataset Lexeme follows its pack senses', () async {
      final house = StableId(Sample.houseLexeme);
      final packSenses = await pack.wordSenses.getByLexeme(house);
      final s = (await store.addSense(house,
              definition: 'where my family lives',
              definitionLanguageCode: 'en'))
          .valueOrNull!;
      final all = await layered.wordSenses.getByLexeme(house);
      expect(all.length, packSenses.length + 1);
      expect(all.last.id, s.id);
      expect(all.last.senseOrder, packSenses.length);
      expect((await store.hostSnapshotOf(s.id))!.headword, 'house');
      expect((await layered.wordSenses.getById(s.id))!.lexemeId, house);
    });

    test('a missing host is NotFound', () async {
      final r = await store.addSense(StableId('lex_missing'),
          definition: 'x', definitionLanguageCode: 'en');
      expect(r.errorOrNull, isA<NotFoundError>());
      expect(await count('user_sense'), 0);
    });

    test('a host that is not installed hides its user senses', () async {
      final away = UserDictionaryStore(
        db: udb,
        text: rules,
        hostLexemes: _OneLexeme(Lexeme(
            id: StableId('lex_gone'),
            lemma: 'gone',
            languageCode: LanguageCode('en'),
            partOfSpeech: 'adj',
            sourceRecordId: StableId('src_gone'))),
      );
      final s = (await away.addSense(StableId('lex_gone'),
              definition: 'away', definitionLanguageCode: 'en'))
          .valueOrNull!;
      expect(await layered.wordSenses.getByLexeme(StableId('lex_gone')), isEmpty);
      expect((await layered.wordSenses.getById(s.id))!.definitionText, 'away');
      expect((await store.hostSnapshotOf(s.id))!.headword, 'gone');
    });

    test('deleting a saved sense orphans the saved item and keeps it',
        () async {
      final e = (await store.createEntry(
              lemma: 'w', languageCode: 'en', partOfSpeech: 'noun'))
          .valueOrNull!;
      final s = (await store.addSense(e.id,
              definition: 'd', definitionLanguageCode: 'en'))
          .valueOrNull!;
      await udb.customStatement(
          'INSERT INTO saved_vocabulary_items VALUES (?, ?, ?, ?, 0, 0, 0)',
          ['item1', s.id.value, 'w', 'd']);
      await store.deleteEntry(e.id);
      final row = await udb
          .customSelect('SELECT * FROM saved_vocabulary_items')
          .getSingle();
      expect(row.read<bool>('is_orphaned'), isTrue);
      expect(row.read<String>('definition_snapshot'), 'd');
    });
  });

  group('translations and examples', () {
    test('a translation on a dataset sense follows its pack translations',
        () async {
      final sense = StableId(Sample.houseSense);
      final before = await pack.translations.getByWordSense(sense);
      final t = (await store.addTranslation(sense,
              text: 'căn nhà', targetLanguageCode: 'vi'))
          .valueOrNull!;
      final all = await layered.translations.getByWordSense(sense);
      expect(all.length, before.length + 1);
      expect(all.last.id, t.id);
      expect(t.senseUnknown, isFalse);
      final u = (await store.updateTranslation(t.id, text: 'ngôi nhà'))
          .valueOrNull!;
      expect(u.targetText, 'ngôi nhà');
      await store.deleteTranslation(t.id);
      expect((await layered.translations.getByWordSense(sense)).length,
          before.length);
    });

    test('examples belong to user senses only', () async {
      final r = await store.addExample(StableId(Sample.houseSense),
          text: 'A house.', languageCode: 'en');
      expect(r.errorOrNull, isA<NotFoundError>());
    });
  });

  group('layered reads', () {
    test('without user content every read equals the pack read', () async {
      for (final id in [Sample.lookLexeme, Sample.houseLexeme, Sample.nhaLexeme]) {
        final l = StableId(id);
        expect((await layered.lexemes.getById(l))!.lemma,
            (await pack.lexemes.getById(l))!.lemma);
        expect([for (final s in await layered.wordSenses.getByLexeme(l)) s.id],
            [for (final s in await pack.wordSenses.getByLexeme(l)) s.id]);
        expect([for (final e in await layered.examples.getByLexeme(l)) e.id],
            [for (final e in await pack.examples.getByLexeme(l)) e.id]);
      }
      expect(
          [for (final l in await layered.lexemes.findByLemma('house')) l.id],
          [for (final l in await pack.lexemes.findByLemma('house')) l.id]);
    });

    test('user entries come first in lemma lookups', () async {
      final e = (await store.createEntry(
              lemma: 'house', languageCode: 'en', partOfSpeech: 'verb'))
          .valueOrNull!;
      final found = await layered.lexemes.findByLemma('house',
          languageCode: LanguageCode('en'));
      expect(found.first.id, e.id);
      expect(found.length,
          1 + (await pack.lexemes.findByLemma('house')).length);
      expect(await layered.lexemes.getForms(e.id), isEmpty);
      expect(await layered.pronunciations.getByLexeme(e.id), isEmpty);
      expect(await layered.wordRelations.getFromLexeme(e.id), isEmpty);
    });
  });
}

final class _OneLexeme implements LexemeRepository {
  _OneLexeme(this.lexeme);
  final Lexeme lexeme;

  @override
  Future<Lexeme?> getById(StableId id) async => id == lexeme.id ? lexeme : null;
  @override
  Future<List<Lexeme>> findByLemma(String lemma,
          {LanguageCode? languageCode}) async =>
      const [];
  @override
  Future<List<LexemeForm>> getForms(StableId lexemeId) async => const [];
  @override
  Future<List<Lexeme>> findByForm(String formText,
          {LanguageCode? languageCode}) async =>
      const [];
  @override
  Future<SourceRecord?> getSourceRecord(StableId sourceRecordId) async => null;
}
