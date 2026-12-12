import 'package:drift/drift.dart' show QueryRow, Variable;
import 'package:lexicon_core/lexicon_core.dart';

import 'user_database.dart';

/// Text helpers the store needs but `lexicon_data` does not own: NFC
/// normalization and Diacritic_Folding must match the search engine's, so
/// the SDK passes `lexicon_search`'s `normalizeQuery` and `foldDiacritics`.
final class UserTextRules {
  const UserTextRules({required this.normalize, required this.fold});

  /// NFC, trimmed, inner whitespace collapsed.
  final String Function(String) normalize;

  /// Diacritic_Folding of the Knowledge_Database `folded_*` columns.
  final String Function(String) fold;
}

/// Length limits of User_Content fields (user-dictionary design).
abstract final class UserContentLimits {
  static const int lemma = 200;
  static const int partOfSpeech = 40;
  static const int definition = 2000;
  static const int translation = 500;
  static const int example = 2000;
}

/// The private user dictionary in the User_Database (user-dictionary
/// Requirements 1 to 3, 5.3): writes, and the `lexicon_core` repository
/// reads over the user tables ([lexemes], [senses], [translations],
/// [examples]).
///
/// [hostLexemes] and [hostSenses] read the installed packs, to check and
/// snapshot the dataset Lexeme or WordSense a User_Sense or
/// User_Translation is attached to. Without them only User_Content can be
/// a host.
final class UserDictionaryStore {
  UserDictionaryStore({
    required this.db,
    required this.text,
    this.hostLexemes,
    this.hostSenses,
    DateTime Function()? clock,
    StableId Function()? idGenerator,
  })  : clock = clock ?? DateTime.now,
        newId = idGenerator ?? UserContentIds.newId {
    lexemes = _UserLexemes(this);
    senses = _UserSenses(this);
    translations = _UserTranslations(this);
    examples = _UserExamples(this);
  }

  final UserDatabase db;
  final UserTextRules text;
  final LexemeRepository? hostLexemes;
  final WordSenseRepository? hostSenses;
  final DateTime Function() clock;
  final StableId Function() newId;

  late final LexemeRepository lexemes;
  late final WordSenseRepository senses;
  late final TranslationRepository translations;
  late final ExampleRepository examples;

  // --- Validation ---------------------------------------------------------

  static Result<String, ValidationError> _text(
      String raw, String field, int max, String Function(String) normalize) {
    final v = normalize(raw);
    if (v.isEmpty) {
      return Failure(ValidationError('$field must not be empty.', field: field));
    }
    if (v.length > max) {
      return Failure(ValidationError('$field is longer than $max characters.',
          field: field));
    }
    return Success(v);
  }

  static Result<LanguageCode, ValidationError> _language(
      String raw, String field) {
    final r = LanguageCode.parse(raw);
    return switch (r) {
      Success(:final value) => Success(value),
      Failure() => Failure(
          ValidationError('$field is not a BCP 47 language tag.', field: field)),
    };
  }

  // --- Entries ------------------------------------------------------------

  /// Creates a User_Entry (Requirement 1.1).
  Future<Result<Lexeme, LkpError>> createEntry({
    required String lemma,
    required String languageCode,
    required String partOfSpeech,
  }) async {
    final l = _text(lemma, 'lemma', UserContentLimits.lemma, text.normalize);
    if (l case Failure(:final error)) return Failure(error);
    final lang = _language(languageCode, 'languageCode');
    if (lang case Failure(:final error)) return Failure(error);
    final pos = _text(partOfSpeech, 'partOfSpeech',
        UserContentLimits.partOfSpeech, text.normalize);
    if (pos case Failure(:final error)) return Failure(error);
    final id = newId();
    final now = clock();
    final lemmaText = l.valueOrNull!;
    await db.customStatement(
        'INSERT INTO user_entry (id, lemma, folded_lemma, language_code, '
        'part_of_speech, created_at, last_modified) VALUES (?, ?, ?, ?, ?, ?, ?)',
        [
          id.value,
          lemmaText,
          text.fold(lemmaText),
          lang.valueOrNull!.tag,
          pos.valueOrNull!,
          _t(now),
          _t(now),
        ]);
    return Success((await lexemes.getById(id))!);
  }

  /// Changes the lemma or part of speech of a User_Entry. The language and
  /// the identifier stay (Requirement 2.1).
  Future<Result<Lexeme, LkpError>> updateEntry(StableId id,
      {String? lemma, String? partOfSpeech}) async {
    if (await _row('user_entry', id) == null) return _missing('User entry');
    final sets = <String>[];
    final args = <Object>[];
    if (lemma != null) {
      final l = _text(lemma, 'lemma', UserContentLimits.lemma, text.normalize);
      if (l case Failure(:final error)) return Failure(error);
      sets.addAll(['lemma = ?', 'folded_lemma = ?']);
      args.addAll([l.valueOrNull!, text.fold(l.valueOrNull!)]);
    }
    if (partOfSpeech != null) {
      final p = _text(partOfSpeech, 'partOfSpeech',
          UserContentLimits.partOfSpeech, text.normalize);
      if (p case Failure(:final error)) return Failure(error);
      sets.add('part_of_speech = ?');
      args.add(p.valueOrNull!);
    }
    if (sets.isNotEmpty) {
      await db.customStatement(
          'UPDATE user_entry SET ${sets.join(', ')}, last_modified = ? '
          'WHERE id = ?',
          [...args, _t(clock()), id.value]);
    }
    return Success((await lexemes.getById(id))!);
  }

  /// Deletes a User_Entry with its senses, their translations and examples,
  /// and marks saved items of those senses orphaned (Requirements 1.5, 5.3).
  Future<Result<void, LkpError>> deleteEntry(StableId id) async {
    if (await _row('user_entry', id) == null) return _missing('User entry');
    await db.transaction(() async {
      final ids = [
        for (final r in await db.customSelect(
            'SELECT id FROM user_sense WHERE lexeme_id = ?',
            variables: [Variable(id.value)]).get())
          r.read<String>('id'),
      ];
      for (final s in ids) {
        await _deleteSenseRows(s);
      }
      await db.customStatement('DELETE FROM user_entry WHERE id = ?', [id.value]);
    });
    return const Success(null);
  }

  /// User_Entries, optionally of one language, by lemma then id.
  Future<List<Lexeme>> listEntries({LanguageCode? languageCode}) async {
    final rows = await db.customSelect(
        'SELECT * FROM user_entry'
        '${languageCode == null ? '' : ' WHERE language_code = ?'} '
        'ORDER BY lemma, id',
        variables: [if (languageCode != null) Variable(languageCode.tag)]).get();
    return [for (final r in rows) _lexeme(r)];
  }

  // --- Senses -------------------------------------------------------------

  /// Adds a User_Sense to a User_Entry or to a dataset Lexeme of an
  /// installed pack (Requirements 1.2, 1.3). It goes after the lexeme's
  /// other User_Senses.
  Future<Result<WordSense, LkpError>> addSense(
    StableId lexemeId, {
    required String definition,
    required String definitionLanguageCode,
  }) async {
    final d = _text(definition, 'definition', UserContentLimits.definition,
        text.normalize);
    if (d case Failure(:final error)) return Failure(error);
    final lang = _language(definitionLanguageCode, 'definitionLanguageCode');
    if (lang case Failure(:final error)) return Failure(error);
    String? hostHeadword;
    String? hostLanguage;
    if (UserContentIds.isUserContent(lexemeId)) {
      if (await _row('user_entry', lexemeId) == null) {
        return _missing('Lexeme');
      }
    } else {
      final host = await hostLexemes?.getById(lexemeId);
      if (host == null) return _missing('Lexeme');
      hostHeadword = host.lemma;
      hostLanguage = host.languageCode.tag;
    }
    final id = newId();
    final now = clock();
    await db.transaction(() async {
      final next = (await db.customSelect(
              'SELECT coalesce(max(sense_order) + 1, 0) AS n FROM user_sense '
              'WHERE lexeme_id = ?',
              variables: [Variable(lexemeId.value)]).getSingle())
          .read<int>('n');
      await db.customStatement(
          'INSERT INTO user_sense (id, lexeme_id, host_headword_snapshot, '
          'host_language_code, definition_text, definition_language_code, '
          'sense_order, created_at, last_modified) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [
            id.value,
            lexemeId.value,
            hostHeadword,
            hostLanguage,
            d.valueOrNull!,
            lang.valueOrNull!.tag,
            next,
            _t(now),
            _t(now),
          ]);
    });
    return Success((await senses.getById(id))!);
  }

  /// Changes the definition of a User_Sense.
  Future<Result<WordSense, LkpError>> updateSense(StableId id,
      {String? definition, String? definitionLanguageCode}) async {
    if (await _row('user_sense', id) == null) return _missing('User sense');
    final sets = <String>[];
    final args = <Object>[];
    if (definition != null) {
      final d = _text(definition, 'definition', UserContentLimits.definition,
          text.normalize);
      if (d case Failure(:final error)) return Failure(error);
      sets.add('definition_text = ?');
      args.add(d.valueOrNull!);
    }
    if (definitionLanguageCode != null) {
      final l = _language(definitionLanguageCode, 'definitionLanguageCode');
      if (l case Failure(:final error)) return Failure(error);
      sets.add('definition_language_code = ?');
      args.add(l.valueOrNull!.tag);
    }
    if (sets.isNotEmpty) {
      await db.customStatement(
          'UPDATE user_sense SET ${sets.join(', ')}, last_modified = ? '
          'WHERE id = ?',
          [...args, _t(clock()), id.value]);
    }
    return Success((await senses.getById(id))!);
  }

  /// Moves a User_Sense to [index] among the User_Senses of its lexeme
  /// (clamped to the valid range).
  Future<Result<WordSense, LkpError>> moveSense(StableId id, int index) async {
    final row = await _row('user_sense', id);
    if (row == null) return _missing('User sense');
    final lexemeId = row.read<String>('lexeme_id');
    await db.transaction(() async {
      final ids = [
        for (final r in await db.customSelect(
            'SELECT id FROM user_sense WHERE lexeme_id = ? '
            'ORDER BY sense_order, id',
            variables: [Variable(lexemeId)]).get())
          r.read<String>('id'),
      ]..remove(id.value);
      ids.insert(index.clamp(0, ids.length), id.value);
      final now = _t(clock());
      for (final (i, s) in ids.indexed) {
        await db.customStatement(
            'UPDATE user_sense SET sense_order = ?, last_modified = '
            'CASE WHEN sense_order = ? THEN last_modified ELSE ? END '
            'WHERE id = ?',
            [i, i, now, s]);
      }
    });
    return Success((await senses.getById(id))!);
  }

  /// Deletes a User_Sense with its translations and examples, and marks
  /// saved items of it orphaned (Requirement 5.3, D8). The remaining
  /// User_Senses of the lexeme are renumbered.
  Future<Result<void, LkpError>> deleteSense(StableId id) async {
    final row = await _row('user_sense', id);
    if (row == null) return _missing('User sense');
    final lexemeId = row.read<String>('lexeme_id');
    await db.transaction(() async {
      await _deleteSenseRows(id.value);
      final rest = await db.customSelect(
          'SELECT id FROM user_sense WHERE lexeme_id = ? '
          'ORDER BY sense_order, id',
          variables: [Variable(lexemeId)]).get();
      for (final (i, r) in rest.indexed) {
        await db.customStatement(
            'UPDATE user_sense SET sense_order = ? WHERE id = ? '
            'AND sense_order <> ?',
            [i, r.read<String>('id'), i]);
      }
    });
    return const Success(null);
  }

  Future<void> _deleteSenseRows(String senseId) async {
    await db.customStatement(
        'DELETE FROM user_example WHERE word_sense_id = ?', [senseId]);
    await db.customStatement(
        'DELETE FROM user_translation WHERE word_sense_id = ?', [senseId]);
    await db.customStatement('DELETE FROM user_sense WHERE id = ?', [senseId]);
    await db.customStatement(
        'UPDATE saved_vocabulary_items SET is_orphaned = 1, last_modified = ? '
        'WHERE word_sense_stable_id = ? AND is_orphaned = 0',
        [_t(clock()), senseId]);
  }

  // --- Translations -------------------------------------------------------

  /// Adds a User_Translation to a User_Sense or to a dataset WordSense of an
  /// installed pack (Requirements 1.2, 1.3).
  Future<Result<Translation, LkpError>> addTranslation(
    StableId wordSenseId, {
    required String text,
    required String targetLanguageCode,
  }) async {
    final t = _text(
        text, 'text', UserContentLimits.translation, this.text.normalize);
    if (t case Failure(:final error)) return Failure(error);
    final lang = _language(targetLanguageCode, 'targetLanguageCode');
    if (lang case Failure(:final error)) return Failure(error);
    if (!await _senseExists(wordSenseId)) return _missing('Word sense');
    final id = newId();
    final now = clock();
    await db.customStatement(
        'INSERT INTO user_translation (id, word_sense_id, target_text, '
        'folded_target_text, target_language_code, created_at, '
        'last_modified) VALUES (?, ?, ?, ?, ?, ?, ?)',
        [
          id.value,
          wordSenseId.value,
          t.valueOrNull!,
          this.text.fold(t.valueOrNull!),
          lang.valueOrNull!.tag,
          _t(now),
          _t(now),
        ]);
    return Success(_translation((await _row('user_translation', id))!));
  }

  Future<Result<Translation, LkpError>> updateTranslation(StableId id,
      {String? text, String? targetLanguageCode}) async {
    if (await _row('user_translation', id) == null) {
      return _missing('User translation');
    }
    final sets = <String>[];
    final args = <Object>[];
    if (text != null) {
      final t = _text(
          text, 'text', UserContentLimits.translation, this.text.normalize);
      if (t case Failure(:final error)) return Failure(error);
      sets.addAll(['target_text = ?', 'folded_target_text = ?']);
      args.addAll([t.valueOrNull!, this.text.fold(t.valueOrNull!)]);
    }
    if (targetLanguageCode != null) {
      final l = _language(targetLanguageCode, 'targetLanguageCode');
      if (l case Failure(:final error)) return Failure(error);
      sets.add('target_language_code = ?');
      args.add(l.valueOrNull!.tag);
    }
    if (sets.isNotEmpty) {
      await db.customStatement(
          'UPDATE user_translation SET ${sets.join(', ')}, last_modified = ? '
          'WHERE id = ?',
          [...args, _t(clock()), id.value]);
    }
    return Success(_translation((await _row('user_translation', id))!));
  }

  Future<Result<void, LkpError>> deleteTranslation(StableId id) async {
    if (await _row('user_translation', id) == null) {
      return _missing('User translation');
    }
    await db.customStatement(
        'DELETE FROM user_translation WHERE id = ?', [id.value]);
    return const Success(null);
  }

  // --- Examples -----------------------------------------------------------

  /// Adds a User_Example to a User_Sense (Requirement 1.2).
  Future<Result<ExampleSentence, LkpError>> addExample(
    StableId wordSenseId, {
    required String text,
    required String languageCode,
  }) async {
    final t =
        _text(text, 'text', UserContentLimits.example, this.text.normalize);
    if (t case Failure(:final error)) return Failure(error);
    final lang = _language(languageCode, 'languageCode');
    if (lang case Failure(:final error)) return Failure(error);
    if (await _row('user_sense', wordSenseId) == null) {
      return _missing('User sense');
    }
    final id = newId();
    final now = clock();
    await db.customStatement(
        'INSERT INTO user_example (id, word_sense_id, sentence_text, '
        'language_code, created_at, last_modified) VALUES (?, ?, ?, ?, ?, ?)',
        [
          id.value,
          wordSenseId.value,
          t.valueOrNull!,
          lang.valueOrNull!.tag,
          _t(now),
          _t(now),
        ]);
    return Success(_example((await _row('user_example', id))!));
  }

  Future<Result<ExampleSentence, LkpError>> updateExample(StableId id,
      {String? text, String? languageCode}) async {
    if (await _row('user_example', id) == null) return _missing('User example');
    final sets = <String>[];
    final args = <Object>[];
    if (text != null) {
      final t =
          _text(text, 'text', UserContentLimits.example, this.text.normalize);
      if (t case Failure(:final error)) return Failure(error);
      sets.add('sentence_text = ?');
      args.add(t.valueOrNull!);
    }
    if (languageCode != null) {
      final l = _language(languageCode, 'languageCode');
      if (l case Failure(:final error)) return Failure(error);
      sets.add('language_code = ?');
      args.add(l.valueOrNull!.tag);
    }
    if (sets.isNotEmpty) {
      await db.customStatement(
          'UPDATE user_example SET ${sets.join(', ')}, last_modified = ? '
          'WHERE id = ?',
          [...args, _t(clock()), id.value]);
    }
    return Success(_example((await _row('user_example', id))!));
  }

  Future<Result<void, LkpError>> deleteExample(StableId id) async {
    if (await _row('user_example', id) == null) return _missing('User example');
    await db.customStatement('DELETE FROM user_example WHERE id = ?', [id.value]);
    return const Success(null);
  }

  // --- Helpers ------------------------------------------------------------

  static int _t(DateTime d) => d.millisecondsSinceEpoch ~/ 1000;

  static DateTime _time(QueryRow r, String col) =>
      DateTime.fromMillisecondsSinceEpoch(r.read<int>(col) * 1000, isUtc: true);

  static Failure<T, LkpError> _missing<T>(String what) =>
      Failure(NotFoundError('$what not found.'));

  Future<bool> _senseExists(StableId id) async =>
      UserContentIds.isUserContent(id)
          ? await _row('user_sense', id) != null
          : await hostSenses?.getById(id) != null;

  Future<QueryRow?> _row(String table, StableId id) => db
      .customSelect('SELECT * FROM $table WHERE id = ?',
          variables: [Variable(id.value)])
      .getSingleOrNull();

  Lexeme _lexeme(QueryRow r) {
    final id = StableId(r.read<String>('id'));
    return Lexeme(
      id: id,
      lemma: r.read<String>('lemma'),
      languageCode: LanguageCode(r.read<String>('language_code')),
      partOfSpeech: r.read<String>('part_of_speech'),
      sourceRecordId: UserContentIds.sourceRecordOf(id),
    );
  }

  WordSense _sense(QueryRow r) {
    final id = StableId(r.read<String>('id'));
    return WordSense(
      id: id,
      lexemeId: StableId(r.read<String>('lexeme_id')),
      definitionText: r.read<String>('definition_text'),
      definitionLanguageCode:
          LanguageCode(r.read<String>('definition_language_code')),
      senseOrder: r.read<int>('sense_order'),
      sourceRecordId: UserContentIds.sourceRecordOf(id),
    );
  }

  Translation _translation(QueryRow r) {
    final id = StableId(r.read<String>('id'));
    return Translation.forSense(
      id: id,
      wordSenseId: StableId(r.read<String>('word_sense_id')),
      targetText: r.read<String>('target_text'),
      targetLanguageCode: LanguageCode(r.read<String>('target_language_code')),
      sourceRecordId: UserContentIds.sourceRecordOf(id),
    );
  }

  ExampleSentence _example(QueryRow r) {
    final id = StableId(r.read<String>('id'));
    return ExampleSentence(
      id: id,
      wordSenseId: StableId(r.read<String>('word_sense_id')),
      text: r.read<String>('sentence_text'),
      languageCode: LanguageCode(r.read<String>('language_code')),
      sourceRecordId: UserContentIds.sourceRecordOf(id),
    );
  }

  /// Host headword snapshot of a User_Sense attached to a dataset Lexeme
  /// (D9), or null.
  Future<({String headword, LanguageCode language})?> hostSnapshotOf(
      StableId senseId) async {
    final r = await _row('user_sense', senseId);
    final h = r?.readNullable<String>('host_headword_snapshot');
    final l = r?.readNullable<String>('host_language_code');
    if (h == null || l == null) return null;
    return (headword: h, language: LanguageCode(l));
  }

  /// Provenance of the User_Content record behind [sourceRecordId] (D5).
  Future<SourceRecord?> sourceRecord(StableId sourceRecordId) async {
    final id = UserContentIds.recordOfSource(sourceRecordId);
    if (id == null) return null;
    for (final (table, lang) in const [
      ('user_entry', 'language_code'),
      ('user_sense', 'definition_language_code'),
      ('user_translation', 'target_language_code'),
      ('user_example', 'language_code'),
    ]) {
      final r = await _row(table, id);
      if (r == null) continue;
      return SourceRecord(
        id: sourceRecordId,
        provenance: userContentProvenance(
          languageCode: LanguageCode(r.read<String>(lang)),
          createdAt: _time(r, 'created_at'),
        ),
      );
    }
    return null;
  }
}

final class _UserLexemes implements LexemeRepository {
  _UserLexemes(this._s);
  final UserDictionaryStore _s;

  @override
  Future<Lexeme?> getById(StableId id) async {
    if (!UserContentIds.isUserContent(id)) return null;
    final r = await _s._row('user_entry', id);
    return r == null ? null : _s._lexeme(r);
  }

  @override
  Future<List<Lexeme>> findByLemma(String lemma,
      {LanguageCode? languageCode}) async {
    final rows = await _s.db.customSelect(
        'SELECT * FROM user_entry WHERE lemma = ?'
        '${languageCode == null ? '' : ' AND language_code = ?'} ORDER BY id',
        variables: [
          Variable(lemma),
          if (languageCode != null) Variable(languageCode.tag),
        ]).get();
    return [for (final r in rows) _s._lexeme(r)];
  }

  @override
  Future<List<LexemeForm>> getForms(StableId lexemeId) async => const [];

  @override
  Future<List<Lexeme>> findByForm(String formText,
          {LanguageCode? languageCode}) async =>
      const [];

  @override
  Future<SourceRecord?> getSourceRecord(StableId sourceRecordId) =>
      _s.sourceRecord(sourceRecordId);
}

final class _UserSenses implements WordSenseRepository {
  _UserSenses(this._s);
  final UserDictionaryStore _s;

  @override
  Future<WordSense?> getById(StableId id) async {
    if (!UserContentIds.isUserContent(id)) return null;
    final r = await _s._row('user_sense', id);
    return r == null ? null : _s._sense(r);
  }

  @override
  Future<List<WordSense>> getByLexeme(StableId lexemeId) async {
    final rows = await _s.db.customSelect(
        'SELECT * FROM user_sense WHERE lexeme_id = ? ORDER BY sense_order, id',
        variables: [Variable(lexemeId.value)]).get();
    return [for (final r in rows) _s._sense(r)];
  }
}

final class _UserTranslations implements TranslationRepository {
  _UserTranslations(this._s);
  final UserDictionaryStore _s;

  @override
  Future<List<Translation>> getByWordSense(StableId wordSenseId) async {
    final rows = await _s.db.customSelect(
        'SELECT * FROM user_translation WHERE word_sense_id = ? '
        'ORDER BY created_at, rowid',
        variables: [Variable(wordSenseId.value)]).get();
    return [for (final r in rows) _s._translation(r)];
  }

  /// User_Translations always name their sense.
  @override
  Future<List<Translation>> getByLexeme(StableId lexemeId) async => const [];
}

final class _UserExamples implements ExampleRepository {
  _UserExamples(this._s);
  final UserDictionaryStore _s;

  @override
  Future<List<ExampleSentence>> getByWordSense(StableId wordSenseId) async {
    final rows = await _s.db.customSelect(
        'SELECT * FROM user_example WHERE word_sense_id = ? '
        'ORDER BY created_at, rowid',
        variables: [Variable(wordSenseId.value)]).get();
    return [for (final r in rows) _s._example(r)];
  }

  /// User_Examples always belong to a sense; read them per sense.
  @override
  Future<List<ExampleSentence>> getByLexeme(StableId lexemeId) async =>
      const [];

  @override
  Future<List<ExampleSentence>> getTranslations(StableId exampleId) async =>
      const [];
}
