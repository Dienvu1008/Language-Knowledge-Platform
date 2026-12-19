/// The media pack build (media task 3.2, design M9): from the core packs of
/// a release, CLDR annotations and Noto artwork to one `<lang>-media` pack
/// per language. Reads local files only.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/pack_tools.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'emoji.dart';

/// License, credit and source of Noto Emoji artwork and of its flag images.
/// The artwork in `2D/svg` carries its own Apache 2.0 `LICENSE` (the
/// repository's root `LICENSE` is the fonts' SIL OFL since 2024); flags in
/// `third_party/region-flags` are public domain. The credit says the files
/// were minified (Apache 2.0 section 4(b)).
const notoEmojiLicense = 'Apache-2.0';
const notoEmojiCredit =
    'Noto Emoji by Google, Apache License 2.0 (minified)';
const notoEmojiSource = 'https://github.com/googlefonts/noto-emoji';
const notoFlagLicense = 'PD';
const notoFlagCredit = 'Flag from Noto Emoji (region-flags), public domain';
const notoFlagSource =
    'https://github.com/googlefonts/noto-emoji/tree/main/third_party/region-flags';

/// The pinned inputs of a media build (M9), recorded in the report.
typedef MediaInputs = ({
  Directory cldr,
  String cldrVersion,
  File emojiTest,
  Directory noto,
  String notoVersion,
});

/// What happened to the pictures of one language.
final class MediaPackReport {
  MediaPackReport(this.language);

  final String language;
  int coreLexemes = 0;
  int nouns = 0;
  int names = 0;
  int emoji = 0;
  final skipped = <String, int>{};
  final byRule = <String, int>{};
  int lexemesWithPictures = 0;
  int illustrations = 0;
  int artworks = 0;
  int bytes = 0;
  int noArtwork = 0;
  int brokenSvg = 0;
  final licenses = <String, int>{};
  final review = <Map<String, Object?>>[];
  SplitPack? pack;

  Map<String, Object?> toJson() => {
        'language': language,
        'coreLexemes': coreLexemes,
        'nouns': nouns,
        'names': names,
        'cldrEmoji': emoji,
        'skipped': skipped,
        'firstPictureByRule': byRule,
        'lexemesWithPictures': lexemesWithPictures,
        'illustrations': illustrations,
        'artworks': artworks,
        'bytes': bytes,
        'noArtwork': noArtwork,
        'brokenSvg': brokenSvg,
        'licenses': licenses,
        'review': review,
        if (pack != null) 'pack': pack!.manifest,
      };
}

/// Builds the media packs of [languages] into [out] from the core packs
/// `knowledge_<lang>-core_<version>.sqlite` in [packs] and returns one
/// report per language. Writes `media_report.json` and adds the packs to
/// `catalog.json` of [out]. Throws a [StateError] when more than 1% of the
/// artwork a language needs is not a readable SVG.
Future<List<MediaPackReport>> buildMediaPacks({
  required Directory packs,
  required String version,
  required Directory out,
  required List<String> languages,
  required MediaInputs inputs,
  int reviewSample = 100,
  void Function(String)? log,
}) async {
  var emojiTestVersion = '';
  final groups =
      readEmojiTest(inputs.emojiTest, version: (v) => emojiTestVersion = v);
  final artwork = readNotoArtwork(inputs.noto);
  log?.call('emoji-test $emojiTestVersion: ${groups.length} emoji; Noto '
      '${inputs.notoVersion}: ${artwork.length} SVG files');
  final reports = <MediaPackReport>[];
  for (final lang in languages) {
    final report = MediaPackReport(lang);
    reports.add(report);
    final core = File('${packs.path}/${packFileName('$lang-core', version)}');
    final db = sqlite.sqlite3.open(core.path, mode: sqlite.OpenMode.readOnly);
    final List<LexemeCandidate> lexemes;
    final String sourceRelease;
    try {
      sourceRelease = db
          .select('SELECT source_release FROM pack_info LIMIT 1')
          .first
          .columnAt(0) as String;
      lexemes = [
        for (final r in db.select(
            'SELECT l.stable_id, l.lemma, l.part_of_speech, '
            '(SELECT count(*) FROM word_sense s WHERE s.lexeme_id = l.stable_id) '
            'FROM lexeme l WHERE l.language_code = ?',
            [lang]))
          (
            id: r.columnAt(0) as String,
            lemma: r.columnAt(1) as String,
            partOfSpeech: (r.columnAt(2) as String?) ?? '',
            senseCount: r.columnAt(3) as int,
          ),
      ];
    } finally {
      db.dispose();
    }
    report.coreLexemes = lexemes.length;
    report.nouns = lexemes.where((l) => l.partOfSpeech == 'noun').length;
    report.names = lexemes.where((l) => l.partOfSpeech == 'name').length;

    final annotations = readCldrAnnotations(inputs.cldr, lang);
    report.emoji = annotations.length;
    final matches = matchEmoji(
        language: lang,
        annotations: annotations,
        groups: groups,
        lexemes: lexemes);
    report.skipped.addAll(matches.skipped);

    // Artwork of the matched emoji, read and minified once.
    final art = <String, MediaPackArtwork>{};
    final unusable = <String>{};
    for (final e in {for (final l in matches.links) l.emoji}) {
      final key = emojiKey(e);
      final a = artwork[key];
      if (a == null) {
        report.noArtwork++;
        unusable.add(e);
        continue;
      }
      final svg = readSvgFile(a.file);
      if (svg == null) {
        report.brokenSvg++;
        unusable.add(e);
        continue;
      }
      final flag = a.kind == NotoKind.flag;
      art[e] = MediaPackArtwork(
        mediaAssetId: 'noto-emoji:$key',
        mediaType: 'image/svg+xml',
        bytes: Uint8List.fromList(utf8.encode(minifySvg(svg))),
        licenseId: flag ? notoFlagLicense : notoEmojiLicense,
        credit: flag ? notoFlagCredit : notoEmojiCredit,
        sourceReference: flag ? notoFlagSource : notoEmojiSource,
      );
    }
    final needed = art.length + unusable.length;
    if (needed > 0 && report.brokenSvg * 100 > needed) {
      throw StateError('$lang: ${report.brokenSvg} of $needed artworks are '
          'not readable SVG files (more than 1%)');
    }

    // Ranks are the order of a lexeme's pictures in the pack.
    final links = <MediaPackLink>[];
    final rules = <String, int>{};
    String? last;
    var rank = 0;
    for (final l in matches.links) {
      if (!art.containsKey(l.emoji)) continue;
      if (l.lexemeId != last) {
        last = l.lexemeId;
        rank = 0;
        rules[l.lexemeId] = l.rank;
      }
      links.add(MediaPackLink(
          lexemeId: l.lexemeId,
          mediaAssetId: art[l.emoji]!.mediaAssetId,
          rank: rank++));
    }
    for (final r in rules.values) {
      final label = EmojiRule.labels[r];
      report.byRule[label] = (report.byRule[label] ?? 0) + 1;
    }
    final usedIds = {for (final l in links) l.mediaAssetId};
    final used = [for (final a in art.values) if (usedIds.contains(a.mediaAssetId)) a];
    report.lexemesWithPictures = rules.length;
    report.illustrations = links.length;
    report.artworks = used.length;
    report.bytes = used.fold(0, (n, a) => n + a.bytes.length);
    for (final a in used) {
      report.licenses[a.licenseId] = (report.licenses[a.licenseId] ?? 0) + 1;
    }

    // A random sample for a person to review (Requirement 2.4).
    final byId = {for (final l in lexemes) l.id: l};
    final firsts = [for (final l in matches.links) if (art.containsKey(l.emoji)) l]
      ..retainWhere((l) => rules[l.lexemeId] == l.rank);
    final seen = <String>{};
    final sample = [for (final l in firsts) if (seen.add(l.lexemeId)) l]
      ..shuffle(Random(20261219));
    for (final l in sample.take(reviewSample)) {
      final lx = byId[l.lexemeId]!;
      report.review.add({
        'lemma': lx.lemma,
        'partOfSpeech': lx.partOfSpeech,
        'emoji': l.emoji,
        'rule': EmojiRule.labels[l.rank],
        'name': annotations[l.emoji]?.names.join(' / ') ?? '',
      });
    }

    if (links.isNotEmpty) {
      report.pack = await writeMediaPack(
        directory: out,
        language: LanguageCode(lang),
        version: version,
        sourceRelease: sourceRelease,
        artworks: used,
        links: links,
        sources: [
          {
            'kind': 'media',
            'files': ['Noto Emoji ${inputs.notoVersion}'],
            'license': report.licenses.keys.toList()..sort(),
            'attribution': '$notoEmojiCredit; flags public domain.',
          },
          {
            'kind': 'annotations',
            'files': [
              'CLDR ${inputs.cldrVersion}',
              'emoji-test.txt $emojiTestVersion',
            ],
            'license': ['Unicode-3.0'],
            'attribution': 'Emoji names from the Unicode CLDR Project.',
          },
        ],
      );
    }
    log?.call('$lang: ${report.lexemesWithPictures} of ${report.coreLexemes} '
        'core lexemes, ${report.illustrations} pictures, ${report.artworks} '
        'artworks, ${(report.bytes / 1048576).toStringAsFixed(2)} MB; by rule '
        '${report.byRule}; no artwork ${report.noArtwork}, broken SVG '
        '${report.brokenSvg}');
  }
  _updateCatalog(out, [for (final r in reports) if (r.pack != null) r.pack!]);
  File('${out.path}/media_report.json').writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert({
        'inputs': {
          'cldr': inputs.cldrVersion,
          'emojiTest': emojiTestVersion,
          'notoEmoji': inputs.notoVersion,
        },
        'languages': [for (final r in reports) r.toJson()],
      })}\n');
  return reports;
}

/// Adds [packs] to `catalog.json` of [out] (replacing earlier entries with
/// the same Pack_Id), or writes one with only them.
void _updateCatalog(Directory out, List<SplitPack> packs) {
  final file = File('${out.path}/catalog.json');
  Map<String, Object?> catalog = {'catalogVersion': 1, 'packs': <Object?>[]};
  if (file.existsSync()) {
    catalog = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
  }
  final ids = {for (final p in packs) p.info.packId};
  catalog['packs'] = [
    for (final e in (catalog['packs'] as List?) ?? const [])
      if (!ids.contains((e as Map)['packId'])) e,
    for (final p in packs) p.manifest,
  ];
  file.writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert(catalog)}\n');
}
