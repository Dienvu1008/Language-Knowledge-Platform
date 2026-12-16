import 'dart:io';

import 'package:glados/glados.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:lexicon_data/pack_testing.dart';

/// Translations by language and indirect translations through English
/// (german-language task 4, property DE3).
final en = LanguageCode('en');
final de = LanguageCode('de');
final vi = LanguageCode('vi');
final src = StableId('src');

/// In-memory records with the three repositories over them.
final class World {
  final lexemes = <Lexeme>[];
  final senses = <WordSense>[];
  final translations = <Translation>[];
  var _n = 0;

  Lexeme lexeme(String lemma, LanguageCode lang, String pos) {
    final l = Lexeme(
        id: StableId('lex${_n++}'),
        lemma: lemma,
        languageCode: lang,
        partOfSpeech: pos,
        sourceRecordId: src);
    lexemes.add(l);
    return l;
  }

  WordSense sense(Lexeme of) {
    final s = WordSense(
        id: StableId('sense${_n++}'),
        lexemeId: of.id,
        definitionText: 'sense of ${of.lemma}',
        definitionLanguageCode: en,
        senseOrder: senses.where((x) => x.lexemeId == of.id).length,
        sourceRecordId: src);
    senses.add(s);
    return s;
  }

  Translation translate(WordSense s, String text, LanguageCode lang) {
    final t = Translation.forSense(
        id: StableId('tr${(_n++).toString().padLeft(4, '0')}'),
        wordSenseId: s.id,
        targetText: text,
        targetLanguageCode: lang,
        sourceRecordId: src);
    translations.add(t);
    return t;
  }

  void translateLexeme(Lexeme l, String text, LanguageCode lang) =>
      translations.add(Translation.forLexeme(
          id: StableId('tr${(_n++).toString().padLeft(4, '0')}'),
          lexemeId: l.id,
          targetText: text,
          targetLanguageCode: lang,
          sourceRecordId: src));

  LanguageCode? ownerLanguage(StableId senseId) {
    final s = senses.where((x) => x.id == senseId).firstOrNull;
    if (s == null) return null;
    return lexemes.where((l) => l.id == s.lexemeId).firstOrNull?.languageCode;
  }

  Future<List<Translation>> withTarget(String text, LanguageCode lang,
          {required LanguageCode sourceLanguage}) async =>
      [
        for (final t in translations)
          if (t.targetText == text &&
              t.targetLanguageCode == lang &&
              t.wordSenseId != null &&
              ownerLanguage(t.wordSenseId!) == sourceLanguage)
            t,
      ]..sort((a, b) => a.id.compareTo(b.id));

  PivotTranslations pivot() => PivotTranslations(
      withTarget: withTarget,
      lexemes: _Lexemes(this),
      senses: _Senses(this),
      translations: _Translations(this));
}

final class _Lexemes implements LexemeRepository {
  _Lexemes(this.w);
  final World w;
  @override
  Future<Lexeme?> getById(StableId id) async =>
      w.lexemes.where((l) => l.id == id).firstOrNull;
  @override
  Future<List<Lexeme>> findByLemma(String lemma,
          {LanguageCode? languageCode}) async =>
      [for (final l in w.lexemes) if (l.lemma == lemma) l];
  @override
  Future<List<Lexeme>> findByForm(String formText,
          {LanguageCode? languageCode}) async =>
      const [];
  @override
  Future<List<LexemeForm>> getForms(StableId lexemeId) async => const [];
  @override
  Future<SourceRecord?> getSourceRecord(StableId sourceRecordId) async => null;
}

final class _Senses implements WordSenseRepository {
  _Senses(this.w);
  final World w;
  @override
  Future<WordSense?> getById(StableId id) async =>
      w.senses.where((s) => s.id == id).firstOrNull;
  @override
  Future<List<WordSense>> getByLexeme(StableId lexemeId) async =>
      [for (final s in w.senses) if (s.lexemeId == lexemeId) s];
}

final class _Translations implements TranslationRepository {
  _Translations(this.w);
  final World w;
  @override
  Future<List<Translation>> getByWordSense(StableId wordSenseId) async =>
      [for (final t in w.translations) if (t.wordSenseId == wordSenseId) t];
  @override
  Future<List<Translation>> getByLexeme(StableId lexemeId) async =>
      [for (final t in w.translations) if (t.lexemeId == lexemeId) t];
}

String _show(TranslationEntry e) =>
    '${e.language.tag}:${e.translation.targetText}'
    '${e.isIndirect ? ' via ${e.viaSense!.id.value}' : ''}';

void main() {
  group('translationsWithTarget', () {
    late Directory tmp;
    late KnowledgePackSet set;

    setUpAll(() async {
      tmp = Directory.systemTemp.createTempSync('lkp_pivot_');
      final file = File('${tmp.path}/sample.sqlite');
      await writeSampleRelease(file);
      set = (await KnowledgePackSet.open([file])).valueOrNull!;
    });
    tearDownAll(() async {
      await set.close();
      tmp.deleteSync(recursive: true);
    });

    test('finds sense translations of the source language by exact text',
        () async {
      final r = await set.translationsWithTarget('nhà', vi, sourceLanguage: en);
      expect([for (final t in r) t.id.value], ['tr_${Sample.houseSense}']);
      expect(r.single.wordSenseId, StableId(Sample.houseSense));
      expect(await set.translationsWithTarget('nha', vi, sourceLanguage: en),
          isEmpty);
      expect(await set.translationsWithTarget('nhà', vi, sourceLanguage: vi),
          isEmpty);
      expect(await set.translationsWithTarget('"', vi, sourceLanguage: en),
          isEmpty);
    });
  });

  group('PivotTranslations', () {
    final w = World();
    final house = w.lexeme('house', en, 'noun');
    final houseSense = w.sense(house);
    final link = w.translate(houseSense, 'Haus', de);
    w.translate(houseSense, 'nhà', vi);
    final home = w.lexeme('home', en, 'noun');
    final homeSense = w.sense(home);
    w.translate(homeSense, 'Haus', de);
    w.translate(homeSense, 'nhà', vi);
    w.translate(homeSense, 'gia đình', vi);
    final haus = w.lexeme('Haus', de, 'noun');
    final hausSense = w.sense(haus);
    w.translate(hausSense, 'house', en);
    final pivot = w.pivot();

    test('direct ones by language, indirect ones marked with their sense',
        () async {
      final r = await pivot.translationsOf(haus, languages: [vi, en]);
      expect(r.map(_show), [
        'vi:nhà via ${houseSense.id.value}',
        'vi:gia đình via ${homeSense.id.value}',
        'en:house',
      ]);
      expect(r.first.viaTranslation, same(link));
    });

    test('the English sense closest to the German definitions comes first',
        () async {
      final v = World();
      final call = v.lexeme('call', en, 'verb');
      final shout = v.sense(call); // "sense of call"; replaced below
      final phone = v.sense(call);
      v.senses
        ..remove(shout)
        ..remove(phone)
        ..addAll([
          WordSense(
              id: shout.id,
              lexemeId: call.id,
              definitionText: 'To shout out loudly.',
              definitionLanguageCode: en,
              senseOrder: 0,
              sourceRecordId: src),
          WordSense(
              id: phone.id,
              lexemeId: call.id,
              definitionText: 'To contact by telephone.',
              definitionLanguageCode: en,
              senseOrder: 1,
              sourceRecordId: src),
        ]);
      v.translate(shout, 'anrufen', de);
      v.translate(shout, 'kêu', vi);
      v.translate(phone, 'anrufen', de);
      v.translate(phone, 'gọi điện', vi);
      final anrufen = v.lexeme('anrufen', de, 'verb');
      v.senses.add(WordSense(
          id: StableId('s-anrufen'),
          lexemeId: anrufen.id,
          definitionText: 'to call, to ring (by telephone)',
          definitionLanguageCode: en,
          senseOrder: 0,
          sourceRecordId: src));
      final p = PivotTranslations(
          withTarget: v.withTarget,
          lexemes: _Lexemes(v),
          senses: _Senses(v),
          translations: _Translations(v),
          stopWords: const {'to', 'by'});
      final r = await p.translationsOf(anrufen, languages: [vi]);
      expect([for (final e in r) e.translation.targetText], ['gọi điện', 'kêu']);
      // Without shared words, translation id order.
      final plain = await v.pivot().translationsOf(
          v.lexeme('anrufen', de, 'verb'),
          languages: [vi]);
      expect([for (final e in plain) e.translation.targetText],
          ['kêu', 'gọi điện']);
    });

    test('Chinese: no part of speech takes any; noun and name are one',
        () async {
      final zh = LanguageCode('zh');
      final v = World();
      final china = v.lexeme('China', en, 'name');
      final s = v.sense(china);
      v.translate(s, '中国', zh);
      v.translate(s, 'Haus', de);
      v.translate(s, 'Trung Quốc', vi);
      final p = v.pivot();
      final via = ['vi:Trung Quốc via ${s.id.value}'];
      expect(
          (await p.translationsOf(v.lexeme('中国', zh, 'unknown'),
                  languages: [vi]))
              .map(_show),
          via);
      expect(
          (await p.translationsOf(v.lexeme('中国', zh, 'noun'), languages: [vi]))
              .map(_show),
          via);
      expect(await p.translationsOf(v.lexeme('中国', zh, 'verb'), languages: [vi]),
          isEmpty);
      // German keeps the strict rule (the place name "Haus").
      expect(await p.translationsOf(v.lexeme('Haus', de, 'noun'), languages: [vi]),
          isEmpty);
    });

    test('a sense of a single-sense lexeme gets them too, none without '
        'languages or when turned off', () async {
      expect(
          (await pivot.translationsOf(haus,
                  senseId: hausSense.id, languages: [vi]))
              .length,
          2);
      expect((await pivot.translationsOf(haus)).map(_show), ['en:house']);
      expect(
          await pivot.translationsOf(haus,
              languages: [vi], includeIndirect: false),
          isEmpty);
    });
  });

  // Feature: german-language, Property DE3: Indirect translations
  // **Validates: Requirements 4.2, 4.3, 4.4**
  const lemmas = ['Haus', 'Tür', 'Bahn', 'Zimmer'];
  const viWords = ['nhà', 'cửa', 'tàu', 'phòng'];
  const pos = ['noun', 'verb'];
  Glados(any.intInRange(0, 1 << 30), ExploreConfig(numRuns: 150)).test(
      'indirect translations go through a matching English sense and only '
      'fill missing languages', (seed) async {
    final r = Random(seed);
    String pick(List<String> xs) => xs[r.nextInt(xs.length)];
    final w = World();
    final english = r.nextInt(4) > 0;
    if (english) {
      for (var i = 0, c = r.nextInt(6); i < c; i++) {
        final l = w.lexeme('en$i', en, pick(pos));
        for (var s = 0, cs = 1 + r.nextInt(3); s < cs; s++) {
          final sense = w.sense(l);
          for (var t = 0, ct = r.nextInt(3); t < ct; t++) {
            w.translate(sense, pick(lemmas), de);
          }
          for (var t = 0, ct = r.nextInt(3); t < ct; t++) {
            w.translate(sense, pick(viWords), vi);
          }
        }
      }
    }
    final x = w.lexeme(pick(lemmas), de, pick(pos));
    final xSenses = [for (var s = 0, c = 1 + r.nextInt(3); s < c; s++) w.sense(x)];
    for (final s in xSenses) {
      if (r.nextInt(3) == 0) w.translate(s, pick(viWords), vi);
      if (r.nextBool()) w.translate(s, 'en word', en);
    }
    if (r.nextInt(4) == 0) w.translateLexeme(x, pick(viWords), vi);
    final senseId =
        r.nextBool() ? xSenses[r.nextInt(xSenses.length)].id : null;

    final result = await w.pivot().translationsOf(x,
        senseId: senseId, languages: [vi, en]);

    final scope = [
      for (final t in w.translations)
        if (senseId != null
            ? t.wordSenseId == senseId
            : (t.lexemeId == x.id ||
                xSenses.any((s) => s.id == t.wordSenseId)))
          t,
    ];
    expect({for (final e in result) if (!e.isIndirect) e.translation.id},
        {for (final t in scope) t.id});
    final attaches = senseId == null || xSenses.length == 1;
    for (final e in result.where((e) => e.isIndirect)) {
      expect(english, isTrue);
      expect(attaches, isTrue);
      expect(e.language, vi);
      expect(scope.any((t) => t.targetLanguageCode == vi), isFalse);
      expect(e.viaTranslation!.targetText, x.lemma);
      expect(e.viaTranslation!.targetLanguageCode, de);
      expect(e.viaTranslation!.wordSenseId, e.viaSense!.id);
      expect(w.ownerLanguage(e.viaSense!.id), en);
      expect(
          w.lexemes
              .firstWhere((l) => l.id == e.viaSense!.lexemeId)
              .partOfSpeech,
          x.partOfSpeech);
      expect(e.translation.wordSenseId, e.viaSense!.id);
    }
    final via = {
      for (final e in result) if (e.isIndirect) e.viaSense!.id,
    };
    expect(via.length, lessThanOrEqualTo(5));
    // Complete: a missing language is filled when some English sense allows.
    final possible = attaches &&
        !scope.any((t) => t.targetLanguageCode == vi) &&
        w.senses.any((s) =>
            w.ownerLanguage(s.id) == en &&
            w.lexemes.firstWhere((l) => l.id == s.lexemeId).partOfSpeech ==
                x.partOfSpeech &&
            w.translations.any((t) =>
                t.wordSenseId == s.id &&
                t.targetText == x.lemma &&
                t.targetLanguageCode == de) &&
            w.translations.any(
                (t) => t.wordSenseId == s.id && t.targetLanguageCode == vi));
    expect(via.isNotEmpty, possible);
  });
}
