import 'dart:convert';

import 'package:lexicon_core/lexicon_core.dart';

import 'pack_info.dart';

/// One pack listed in a Pack_Catalog (language-packs Requirement 3.1).
final class CatalogEntry {
  CatalogEntry({
    required this.packId,
    required this.version,
    required this.language,
    required this.tier,
    required List<String> dependsOn,
    required this.file,
    required this.size,
    required this.sha256,
    required Map<String, int> counts,
    required List<String> licenses,
  })  : dependsOn = List.unmodifiable(dependsOn),
        counts = Map.unmodifiable(counts),
        licenses = List.unmodifiable(licenses);

  final String packId;
  final String version;
  final LanguageCode language;
  final PackTier tier;
  final List<String> dependsOn;

  /// File name of the pack database, relative to the catalog.
  final String file;
  final int size;

  /// Lowercase hex SHA-256 of the database file.
  final String sha256;
  final Map<String, int> counts;
  final List<String> licenses;
}

/// What to do to bring an installed Pack_Set up to a catalog
/// (Requirement 3.3).
final class PackPlan {
  const PackPlan({
    required this.notInstalled,
    required this.updates,
    required this.missingDependencies,
  });

  /// Catalog packs that are not installed.
  final List<CatalogEntry> notInstalled;

  /// Catalog packs whose version is newer than the installed one.
  final List<CatalogEntry> updates;

  /// Pack_Ids that installed packs depend on but that are not installed,
  /// sorted.
  final List<String> missingDependencies;
}

/// A parsed `catalog.json` written by `split_release`.
final class PackCatalog {
  PackCatalog._(this.catalogVersion, this.sourceRelease, this.packs);

  final int catalogVersion;
  final String sourceRelease;
  final List<CatalogEntry> packs;

  /// The entry of [packId], or null.
  CatalogEntry? entry(String packId) {
    for (final p in packs) {
      if (p.packId == packId) return p;
    }
    return null;
  }

  /// Parses [json]. Malformed input gives a [ValidationError] naming the
  /// field (Requirement 3.2).
  static Result<PackCatalog, ValidationError> parse(String json) {
    Failure<PackCatalog, ValidationError> bad(String field) =>
        Failure(ValidationError('Malformed pack catalog.', field: field));
    final Object? decoded;
    try {
      decoded = jsonDecode(json);
    } on FormatException {
      return bad('json');
    }
    if (decoded is! Map) return bad('catalog');
    final version = decoded['catalogVersion'];
    final source = decoded['sourceRelease'];
    final packs = decoded['packs'];
    if (version is! int || version != 1) return bad('catalogVersion');
    if (source is! String) return bad('sourceRelease');
    if (packs is! List) return bad('packs');
    final entries = <CatalogEntry>[];
    final ids = <String>{};
    for (final (i, p) in packs.indexed) {
      final field = 'packs[$i]';
      if (p is! Map) return bad(field);
      final packId = p['packId'];
      final v = p['version'];
      final lang = p['language'];
      final tier = p['tier'];
      final deps = p['dependsOn'];
      final file = p['file'];
      final size = p['size'];
      final sha = p['sha256'];
      final counts = p['counts'];
      final licenses = p['licenses'];
      if (packId is! String || !ids.add(packId)) return bad('$field.packId');
      if (v is! String || v.isEmpty) return bad('$field.version');
      if (lang is! String) return bad('$field.language');
      final language = LanguageCode.parse(lang);
      if (language is! Success<LanguageCode, ValidationError>) {
        return bad('$field.language');
      }
      final t = tier is String ? PackTier.tryParse(tier) : null;
      if (t == null) return bad('$field.tier');
      if (packId != PackInfo.idOf(language.value, t)) {
        return bad('$field.packId');
      }
      if (deps is! List || deps.any((d) => d is! String)) {
        return bad('$field.dependsOn');
      }
      if (file is! String ||
          file.isEmpty ||
          file.contains('/') ||
          file.contains(r'\') ||
          file.contains('..')) {
        return bad('$field.file');
      }
      if (size is! int || size < 0) return bad('$field.size');
      if (sha is! String || !RegExp(r'^[0-9a-f]{64}$').hasMatch(sha)) {
        return bad('$field.sha256');
      }
      if (counts is! Map || counts.values.any((c) => c is! int)) {
        return bad('$field.counts');
      }
      if (licenses is! List || licenses.any((l) => l is! String)) {
        return bad('$field.licenses');
      }
      entries.add(CatalogEntry(
        packId: packId,
        version: v,
        language: language.value,
        tier: t,
        dependsOn: [...deps.cast<String>()]..sort(),
        file: file,
        size: size,
        sha256: sha,
        counts: {
          for (final e in counts.entries) '${e.key}': e.value as int,
        },
        licenses: licenses.cast<String>(),
      ));
    }
    for (final (i, e) in entries.indexed) {
      for (final d in e.dependsOn) {
        if (!ids.contains(d)) return bad('packs[$i].dependsOn');
      }
    }
    return Success(PackCatalog._(version, source, List.unmodifiable(entries)));
  }

  /// Compares the catalog with the [installed] packs. Versions compare as
  /// strings, so date versions (`YYYY.MM.DD`) order correctly. Legacy files
  /// are ignored.
  PackPlan plan(List<PackInfo> installed) {
    final byId = {
      for (final p in installed)
        if (!p.isLegacy) p.packId: p,
    };
    return PackPlan(
      notInstalled: [
        for (final e in packs)
          if (!byId.containsKey(e.packId)) e,
      ],
      updates: [
        for (final e in packs)
          if (byId[e.packId] case final p?)
            if (e.version.compareTo(p.packVersion) > 0) e,
      ],
      missingDependencies: {
        for (final p in byId.values)
          for (final d in p.dependsOn)
            if (!byId.containsKey(d)) d,
      }.toList()
        ..sort(),
    );
  }
}
