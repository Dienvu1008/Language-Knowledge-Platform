// Counts the lexeme_form rows of packs or releases by language and kind,
// and checks that languages without inflection (`uninflectedLanguages`,
// Vietnamese) have alternative spellings only (Quick Lookup L11, ADR 0019).
//
//   dart run tool/form_kind_report.dart <pack-or-release.sqlite | directory>...
//
// Exits with 1 when such a language has a form of another kind.
import 'dart:io';

import 'package:lexicon_core/lexicon_core.dart';
import 'package:sqlite3/sqlite3.dart';

void main(List<String> args) {
  final files = <File>[
    for (final a in args)
      if (FileSystemEntity.isDirectorySync(a))
        ...(Directory(a)
            .listSync()
            .whereType<File>()
            .where((f) => f.path.endsWith('.sqlite'))
            .toList()
          ..sort((x, y) => x.path.compareTo(y.path)))
      else
        File(a),
  ];
  if (files.isEmpty) {
    stderr.writeln('usage: form_kind_report.dart <file.sqlite | dir>...');
    exitCode = 64;
    return;
  }
  var bad = 0;
  for (final f in files) {
    final db = sqlite3.open(f.path, mode: OpenMode.readOnly);
    try {
      final hasForms = db
          .select("SELECT 1 FROM sqlite_master WHERE name = 'lexeme_form'")
          .isNotEmpty;
      final rows = hasForms
          ? db.select('SELECT l.language_code AS lang, f.kind AS kind, '
              'count(*) AS n FROM lexeme_form f JOIN lexeme l '
              'ON l.stable_id = f.lexeme_id GROUP BY 1, 2 ORDER BY 1, 2')
          : const <Row>[];
      final byLang = <String, List<String>>{};
      for (final r in rows) {
        final lang = r['lang'] as String;
        final kind = r['kind'] as String;
        byLang.putIfAbsent(lang, () => []).add('$kind=${r['n']}');
        if (uninflectedLanguages.contains(lang) &&
            kind != LexemeFormKind.alternativeSpelling.name) {
          bad++;
        }
      }
      final summary = byLang.isEmpty
          ? 'no forms'
          : byLang.entries.map((e) => '${e.key}: ${e.value.join(', ')}').join('; ');
      stdout.writeln('${f.uri.pathSegments.last}: $summary');
    } finally {
      db.close();
    }
  }
  if (bad > 0) {
    stdout.writeln('FAIL: $bad language/kind pairs of a language without '
        'inflection ($uninflectedLanguages) are not alternativeSpelling');
    exitCode = 1;
  } else {
    stdout.writeln('OK: languages without inflection have alternative '
        'spellings only');
  }
}
