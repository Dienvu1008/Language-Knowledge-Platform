// Shared helpers for the examples: locating the Knowledge_Database and
// printing a dictionary entry. Only the public lexicon_sdk API is used.
import 'dart:io';

import 'package:lexicon_sdk/lexicon_sdk.dart';

/// File name of the release the examples are written against.
const String defaultDatabaseFile = 'knowledge_2026.12.08.sqlite';

/// Finds the Knowledge_Database: `--db <path>`, then the `LKP_KNOWLEDGE_DB`
/// environment variable, then `example/data/<defaultDatabaseFile>` (where
/// `download_release.dart` puts it).
File locateDatabase(List<String> args) {
  final i = args.indexOf('--db');
  if (i >= 0 && i + 1 < args.length) return File(args[i + 1]);
  final env = Platform.environment['LKP_KNOWLEDGE_DB'];
  if (env != null && env.isNotEmpty) return File(env);
  return File.fromUri(Platform.script.resolve('data/$defaultDatabaseFile'));
}

/// Opens the SDK over [knowledge] and, if given, a User_Database file.
/// Exits with a hint when the database is missing.
Future<LexiconSdk> openSdk(File knowledge, {File? user}) async {
  if (!knowledge.existsSync()) {
    stderr
      ..writeln('Knowledge_Database not found: ${knowledge.path}')
      ..writeln('Download it with:  dart run example/download_release.dart')
      ..writeln('or pass --db <path to knowledge_*.sqlite>.');
    exit(66);
  }
  final opened = await LexiconSdkBuilder()
      .openFiles(knowledgeDatabase: knowledge, userDatabase: user);
  return switch (opened) {
    Success(:final value) => value,
    Failure(:final error) => _fail(error),
  };
}

Never _fail(LkpError error) {
  stderr.writeln('Could not open the dictionary: ${error.message}');
  exit(1);
}

/// Unwraps [result], printing the error and returning [fallback] on failure.
T orElse<T>(Result<T, LkpError> result, T fallback) => switch (result) {
      Success(:final value) => value,
      Failure(:final error) => () {
          stderr.writeln('  ! ${error.code}: ${error.message}');
          return fallback;
        }(),
    };

/// One search hit per lexeme, in search order.
List<SearchResult> distinctLexemes(List<SearchResult> results) {
  final seen = <StableId>{};
  return [
    for (final r in results)
      if (seen.add(r.lexemeId)) r,
  ];
}

/// Display names of the gloss languages.
const Map<String, String> languageNames = {'en': 'English', 'vi': 'Vietnamese'};

/// Prints a lexeme with its pronunciations, senses grouped by gloss language,
/// examples, translations and attribution. [maxSenses] limits the senses
/// shown per gloss language; null shows all.
Future<void> printEntry(LexiconSdk sdk, StableId lexemeId,
    {int? maxSenses = 5, int maxExamples = 1, StringSink? out}) async {
  final o = out ?? stdout;
  final lexeme = orElse<Lexeme?>(await sdk.knowledge.getLexeme(lexemeId), null);
  if (lexeme == null) return;
  o.writeln('${lexeme.lemma}  (${lexeme.languageCode.tag}, '
      '${lexeme.partOfSpeech})');

  final prons = orElse(
      await sdk.knowledge.getPronunciations(lexemeId), const <Pronunciation>[]);
  final shown = <String>{};
  final ipa = [
    for (final p in prons)
      if (shown.add('${p.ipa}|${p.region}'))
        p.region == null ? p.ipa : '${p.ipa} ${p.region}',
  ];
  if (ipa.isNotEmpty) {
    final more = ipa.length > 4 ? '  (+${ipa.length - 4} more)' : '';
    o.writeln('  ${ipa.take(4).join(' · ')}$more');
  }

  final senses =
      orElse(await sdk.knowledge.getSenses(lexemeId), const <WordSense>[]);
  final byLanguage = <String, List<WordSense>>{};
  for (final s in senses) {
    byLanguage.putIfAbsent(s.definitionLanguageCode.tag, () => []).add(s);
  }
  final translations = <String, Set<String>>{};
  void addTranslations(List<Translation> ts) {
    for (final t in ts) {
      translations
          .putIfAbsent(t.targetLanguageCode.tag, () => <String>{})
          .add(t.targetText);
    }
  }

  addTranslations(orElse(await sdk.knowledge.getTranslationsOfLexeme(lexemeId),
      const <Translation>[]));
  for (final entry in byLanguage.entries) {
    final list = entry.value;
    final name = languageNames[entry.key] ?? entry.key;
    o.writeln('  $name glosses (${list.length}):');
    final limit = maxSenses ?? list.length;
    for (var i = 0; i < list.length; i++) {
      final sense = list[i];
      // Translations are collected for every sense, also the hidden ones.
      addTranslations(orElse(
          await sdk.knowledge.getTranslationsOfSense(sense.id),
          const <Translation>[]));
      if (i >= limit) continue;
      o.writeln('    ${i + 1}. ${sense.definitionText}');
      if (maxExamples > 0) {
        final examples = orElse(
            await sdk.knowledge.getExamplesOfSense(sense.id),
            const <ExampleSentence>[]);
        for (final e in examples.take(maxExamples)) {
          o.writeln('       e.g. ${e.text}');
        }
      }
    }
    if (list.length > limit) o.writeln('    ... ${list.length - limit} more');
  }
  if (senses.isEmpty) o.writeln('  (no glosses)');

  for (final t in translations.entries) {
    o.writeln('  -> ${t.key}: ${t.value.take(12).join(', ')}'
        '${t.value.length > 12 ? ', ...' : ''}');
  }

  // Attribution is required by CC BY-SA 4.0: show it with the record.
  final sources = <String>{};
  for (final s in senses) {
    final a =
        orElse<RecordAttribution?>(await sdk.attributionForSense(s), null);
    if (a != null) sources.add('${a.sourceName} (${a.licenseId})');
  }
  final lexAttr =
      orElse<RecordAttribution?>(await sdk.attributionForLexeme(lexeme), null);
  if (lexAttr != null) {
    sources.add('${lexAttr.sourceName} (${lexAttr.licenseId})');
  }
  o.writeln('  Source: ${sources.join(', ')}');
}

/// Attribution line to print once per session (CC BY-SA 4.0).
const String attributionNotice =
    'Dictionary data: Wiktionary contributors, via Kaikki.org (Wiktextract), '
    'CC BY-SA 4.0.';
