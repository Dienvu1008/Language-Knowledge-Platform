import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:lexicon_core/lexicon_core.dart';

import '../knowledge/knowledge_database.dart' show KnowledgeDatabase;
import '../knowledge/knowledge_repositories.dart';
import 'pack_info.dart';
import 'pack_source.dart' show mergeDataSources;

/// The installed packs opened together (language-packs Requirement 4).
///
/// Each pack is its own read-only [KnowledgeDatabase] with its own
/// [KnowledgeRepositories]; [repositories] combines them so that every read
/// over the full Pack_Set returns what the unsplit release returns
/// (decision D2). A record that points into a pack that is not installed (a
/// Soft_Reference) is left out without an error.
final class KnowledgePackSet {
  KnowledgePackSet._(this.packs, this.packRepositories)
      : languages = Set.unmodifiable({for (final p in packs) ...p.languages}),
        lexemes = packRepositories.length == 1
            ? packRepositories.single.lexemes
            : _Lexemes(packRepositories),
        wordSenses = packRepositories.length == 1
            ? packRepositories.single.wordSenses
            : _WordSenses(packRepositories),
        translations = packRepositories.length == 1
            ? packRepositories.single.translations
            : _Translations(packRepositories),
        pronunciations = packRepositories.length == 1
            ? packRepositories.single.pronunciations
            : _Pronunciations(packRepositories),
        examples = packRepositories.length == 1
            ? packRepositories.single.examples
            : _Examples(packRepositories),
        wordRelations = packRepositories.length == 1
            ? packRepositories.single.wordRelations
            : _WordRelations(packRepositories);

  /// Pack descriptions in pack order: by language, then core, ext, full.
  final List<PackInfo> packs;

  /// Per-pack repositories, in the order of [packs].
  final List<KnowledgeRepositories> packRepositories;

  /// Lexeme languages of the installed packs.
  final Set<LanguageCode> languages;

  /// Repositories over the whole Pack_Set. With one pack they are that
  /// pack's own repositories.
  final LexemeRepository lexemes;
  final WordSenseRepository wordSenses;
  final TranslationRepository translations;
  final PronunciationRepository pronunciations;
  final ExampleRepository examples;
  final WordRelationRepository wordRelations;

  /// Opens [files] read-only as one Pack_Set. Fails with a
  /// [DatabaseOpenError] naming the file or pack when a file cannot be
  /// opened, two packs share a Pack_Id, a dependency is missing, or a file
  /// without `pack_info` is opened together with others (a single legacy
  /// release opens as the pack `legacy`). Nothing stays open on failure.
  static Future<Result<KnowledgePackSet, DatabaseOpenError>> open(
      List<File> files) async {
    if (files.length > 1) {
      // Each pack has its own connection, so Drift's debug warning about
      // several instances of one database class does not apply.
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    }
    final dbs = <KnowledgeDatabase>[];
    for (final f in files) {
      if (!f.existsSync()) {
        await _closeAll(dbs);
        // File names only: paths may contain the user's name.
        return Failure(DatabaseOpenError(
            'Pack file not found: ${f.uri.pathSegments.last}'));
      }
      try {
        dbs.add(KnowledgeDatabase.openReadOnly(f));
      } catch (e) {
        await _closeAll(dbs);
        return Failure(DatabaseOpenError('Could not open pack '
            '${f.uri.pathSegments.last}: ${e.runtimeType}'));
      }
    }
    return fromDatabases(dbs);
  }

  /// Like [open] over databases that are already open. The set takes
  /// ownership: they are closed on failure and by [close].
  static Future<Result<KnowledgePackSet, DatabaseOpenError>> fromDatabases(
      List<KnowledgeDatabase> dbs) async {
    Future<Result<KnowledgePackSet, DatabaseOpenError>> fail(
        String message) async {
      await _closeAll(dbs);
      return Failure(DatabaseOpenError(message));
    }

    if (dbs.isEmpty) return fail('No pack files given.');
    final entries = <(PackInfo, KnowledgeRepositories)>[];
    for (final db in dbs) {
      final info = await PackInfo.read(db);
      if (info case Failure(:final error)) return fail(error.message);
      final repos = await KnowledgeRepositories.fromDatabase(db);
      if (repos case Failure(:final error)) {
        // fromDatabase closed this one.
        dbs.remove(db);
        return fail(error.message);
      }
      entries.add((info.valueOrNull!, repos.valueOrNull!));
    }

    final ids = <String>{};
    for (final (info, _) in entries) {
      if (info.isLegacy && entries.length > 1) {
        return fail('A file without pack_info cannot be opened together '
            'with other packs.');
      }
      if (!ids.add(info.packId)) {
        return fail('Duplicate pack ${info.packId}.');
      }
    }
    for (final (info, _) in entries) {
      for (final d in info.dependsOn) {
        if (!ids.contains(d)) {
          return fail('Pack ${info.packId} needs pack $d, which is not '
              'installed.');
        }
      }
    }
    entries.sort((a, b) => comparePacks(a.$1, b.$1));
    return Success(KnowledgePackSet._(
      List.unmodifiable([for (final e in entries) e.$1]),
      List.unmodifiable([for (final e in entries) e.$2]),
    ));
  }

  /// Pack order: language, then tier (core, ext, full, audio, legacy,
  /// media), then Pack_Id.
  static int comparePacks(PackInfo a, PackInfo b) {
    final la = a.language?.tag ?? '', lb = b.language?.tag ?? '';
    var c = la.compareTo(lb);
    if (c != 0) return c;
    c = a.tier.index.compareTo(b.tier.index);
    return c != 0 ? c : a.packId.compareTo(b.packId);
  }

  /// Distinct multiword lemmas of [language] over the packs of that
  /// language, sorted (see [KnowledgeRepositories.multiwordLemmas]).
  Future<List<String>> multiwordLemmas(LanguageCode language,
      {int? maxWords}) async {
    final out = <String>{};
    for (final (i, p) in packs.indexed) {
      if (!p.languages.contains(language)) continue;
      out.addAll(await packRepositories[i]
          .multiwordLemmas(language, maxWords: maxWords));
    }
    return out.toList()..sort();
  }

  /// Distinct single-word lemmas of [language] over the packs of that
  /// language (see [KnowledgeRepositories.singleWordLemmas]).
  Future<Set<String>> singleWordLemmas(LanguageCode language,
      {int minLength = 1}) async {
    final out = <String>{};
    for (final (i, p) in packs.indexed) {
      if (!p.languages.contains(language)) continue;
      out.addAll(await packRepositories[i]
          .singleWordLemmas(language, minLength: minLength));
    }
    return out;
  }

  /// Whether an audio pack of [language] is installed (pm-2-audio D3).
  bool hasAudio(LanguageCode language) => packs.any(
      (p) => p.tier == PackTier.audio && p.languages.contains(language));

  /// The recordings of [lexemeId] over the audio packs (see
  /// [KnowledgeRepositories.audioClips]); empty without one.
  Future<List<AudioClip>> audioClips(StableId lexemeId) async => [
        for (final (i, p) in packs.indexed)
          if (p.tier == PackTier.audio)
            ...await packRepositories[i].audioClips(lexemeId),
      ];

  /// The sources of every open pack, merged: one [DataSource] per source,
  /// version, kind and license, with the Pack_Ids that hold it
  /// (release-readiness R3).
  Future<List<DataSource>> dataSources() async => mergeDataSources({
        for (final (i, p) in packs.indexed)
          p.packId: await packRepositories[i].dataSources(),
      });

  /// Whether a media pack of [language] is installed (media design M5).
  bool hasMedia(LanguageCode language) => packs.any(
      (p) => p.tier == PackTier.media && p.languages.contains(language));

  /// The pictures of [lexemeId] over the media packs (see
  /// [KnowledgeRepositories.illustrations]); empty without one.
  Future<List<Illustration>> illustrations(StableId lexemeId) async => [
        for (final (i, p) in packs.indexed)
          if (p.tier == PackTier.media)
            ...await packRepositories[i].illustrations(lexemeId),
      ];

  /// Words of [language] with their Zipf values over the packs of that
  /// language (see [KnowledgeRepositories.wordFrequencies]). A word in
  /// several packs takes its highest value.
  Future<Map<String, double?>> wordFrequencies(LanguageCode language) async {
    final out = <String, double?>{};
    for (final (i, p) in packs.indexed) {
      if (!p.languages.contains(language)) continue;
      for (final e
          in (await packRepositories[i].wordFrequencies(language)).entries) {
        final old = out[e.key];
        final v = e.value;
        if (!out.containsKey(e.key) || (v != null && (old == null || v > old))) {
          out[e.key] = v;
        }
      }
    }
    return out;
  }

  /// Sense-level translations of [sourceLanguage] senses into [targetText]
  /// over the packs of that language, ordered by stable id (see
  /// [KnowledgeRepositories.translationsWithTarget]). Empty when no pack of
  /// [sourceLanguage] is installed.
  Future<List<Translation>> translationsWithTarget(
      String targetText, LanguageCode targetLanguage,
      {required LanguageCode sourceLanguage}) async {
    final out = <Translation>[];
    for (final (i, p) in packs.indexed) {
      if (!p.languages.contains(sourceLanguage)) continue;
      out.addAll(await packRepositories[i].translationsWithTarget(
          targetText, targetLanguage,
          sourceLanguage: sourceLanguage));
    }
    return out..sort((a, b) => a.id.compareTo(b.id));
  }

  Future<void> close() async {
    for (final r in packRepositories) {
      await r.close();
    }
  }

  static Future<void> _closeAll(List<KnowledgeDatabase> dbs) async {
    for (final db in dbs) {
      try {
        await db.close();
      } catch (_) {}
    }
  }

}

/// SQLite's BINARY collation order (UTF-8 bytes, which is code point
/// order), as used by `ORDER BY stable_id`.
int _binary(String a, String b) {
  final x = a.runes.iterator, y = b.runes.iterator;
  while (true) {
    final hx = x.moveNext(), hy = y.moveNext();
    if (!hx || !hy) return hx == hy ? 0 : (hx ? 1 : -1);
    final c = x.current.compareTo(y.current);
    if (c != 0) return c;
  }
}

/// First non-null result in pack order (identifiers are unique across
/// packs, so at most one pack has the record).
Future<T?> _first<T>(List<KnowledgeRepositories> packs,
    Future<T?> Function(KnowledgeRepositories p) read) async {
  for (final p in packs) {
    final v = await read(p);
    if (v != null) return v;
  }
  return null;
}

/// Concatenation in pack order. Used for reads by owner: only the owner's
/// pack has rows, so the single pack's order is kept.
Future<List<T>> _concat<T>(List<KnowledgeRepositories> packs,
        Future<List<T>> Function(KnowledgeRepositories p) read) async =>
    [for (final p in packs) ...await read(p)];

/// Union deduplicated by identifier and sorted like `ORDER BY stable_id`.
Future<List<Lexeme>> _unionById(List<KnowledgeRepositories> packs,
    Future<List<Lexeme>> Function(KnowledgeRepositories p) read) async {
  final byId = <String, Lexeme>{};
  for (final p in packs) {
    for (final l in await read(p)) {
      byId.putIfAbsent(l.id.value, () => l);
    }
  }
  return byId.values.toList()..sort((a, b) => _binary(a.id.value, b.id.value));
}

final class _Lexemes implements LexemeRepository {
  _Lexemes(this._packs);
  final List<KnowledgeRepositories> _packs;

  @override
  Future<Lexeme?> getById(StableId id) =>
      _first(_packs, (p) => p.lexemes.getById(id));

  @override
  Future<List<Lexeme>> findByLemma(String lemma,
          {LanguageCode? languageCode}) =>
      _unionById(_packs,
          (p) => p.lexemes.findByLemma(lemma, languageCode: languageCode));

  @override
  Future<List<Lexeme>> findByForm(String formText,
          {LanguageCode? languageCode}) =>
      _unionById(_packs,
          (p) => p.lexemes.findByForm(formText, languageCode: languageCode));

  @override
  Future<List<LexemeForm>> getForms(StableId lexemeId) =>
      _concat(_packs, (p) => p.lexemes.getForms(lexemeId));

  @override
  Future<SourceRecord?> getSourceRecord(StableId sourceRecordId) =>
      _first(_packs, (p) => p.lexemes.getSourceRecord(sourceRecordId));
}

final class _WordSenses implements WordSenseRepository {
  _WordSenses(this._packs);
  final List<KnowledgeRepositories> _packs;

  @override
  Future<WordSense?> getById(StableId id) =>
      _first(_packs, (p) => p.wordSenses.getById(id));

  @override
  Future<List<WordSense>> getByLexeme(StableId lexemeId) =>
      _concat(_packs, (p) => p.wordSenses.getByLexeme(lexemeId));
}

final class _Translations implements TranslationRepository {
  _Translations(this._packs);
  final List<KnowledgeRepositories> _packs;

  @override
  Future<List<Translation>> getByWordSense(StableId wordSenseId) =>
      _concat(_packs, (p) => p.translations.getByWordSense(wordSenseId));

  @override
  Future<List<Translation>> getByLexeme(StableId lexemeId) =>
      _concat(_packs, (p) => p.translations.getByLexeme(lexemeId));
}

final class _Pronunciations implements PronunciationRepository {
  _Pronunciations(this._packs);
  final List<KnowledgeRepositories> _packs;

  @override
  Future<List<Pronunciation>> getByLexeme(StableId lexemeId) =>
      _concat(_packs, (p) => p.pronunciations.getByLexeme(lexemeId));

  @override
  Future<List<Pronunciation>> getByLexemeForm(StableId lexemeFormId) =>
      _concat(_packs, (p) => p.pronunciations.getByLexemeForm(lexemeFormId));
}

final class _Examples implements ExampleRepository {
  _Examples(this._packs);
  final List<KnowledgeRepositories> _packs;

  @override
  Future<List<ExampleSentence>> getByWordSense(StableId wordSenseId) =>
      _concat(_packs, (p) => p.examples.getByWordSense(wordSenseId));

  // A lexeme's own examples and its linked corpus sentences are all in the
  // lexeme's pack (decision D3).
  @override
  Future<List<ExampleSentence>> getByLexeme(StableId lexemeId) =>
      _concat(_packs, (p) => p.examples.getByLexeme(lexemeId));

  /// Translation ids from every pack holding [exampleId], each target read
  /// from the packs that hold it. A target in no installed pack is skipped
  /// (Soft_Reference, Requirement 4.4). A corpus sentence copied into
  /// several packs takes the smallest lexeme linked to it in any of them,
  /// as in the unsplit release.
  @override
  Future<List<ExampleSentence>> getTranslations(StableId exampleId) async {
    final ids = <String>{};
    for (final p in _packs) {
      for (final id in await p.exampleTranslationIds(exampleId)) {
        ids.add(id.value);
      }
    }
    final out = <ExampleSentence>[];
    for (final id in ids.toList()..sort(_binary)) {
      StoredExample? row;
      StableId? linked;
      for (final p in _packs) {
        final r = await p.storedExample(StableId(id));
        if (r == null) continue;
        row ??= r;
        final l = r.linkedLexemeId;
        if (l != null && (linked == null || _binary(l.value, linked.value) < 0)) {
          linked = l;
        }
      }
      if (row == null) continue;
      final lexemeId = row.lexemeId ?? linked;
      if (row.wordSenseId == null && lexemeId == null) continue;
      out.add(ExampleSentence(
        id: row.id,
        wordSenseId: row.wordSenseId,
        lexemeId: lexemeId,
        text: row.text,
        languageCode: row.languageCode,
        sourceRecordId: row.sourceRecordId,
      ));
    }
    return out;
  }
}

final class _WordRelations implements WordRelationRepository {
  _WordRelations(this._packs);
  final List<KnowledgeRepositories> _packs;

  @override
  Future<List<WordRelation>> getFromLexeme(StableId lexemeId,
          {WordRelationType? type}) =>
      _concat(_packs, (p) => p.wordRelations.getFromLexeme(lexemeId, type: type));
}
