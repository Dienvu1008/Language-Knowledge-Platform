/// One source whose content or values are in a pack, with its license and
/// attribution (release-readiness R2, R3): what an app's credits screen
/// lists.
final class DataSource {
  DataSource({
    required this.name,
    required this.kind,
    required this.licenseId,
    required this.attribution,
    this.version = '',
    String? licenseUrl,
    this.sourceUrl = '',
    List<String> packIds = const [],
  })  : licenseUrl = licenseUrl ?? licenseUrlFor(licenseId),
        packIds = List.unmodifiable(packIds) {
    if (name.trim().isEmpty) throw ArgumentError.value(name, 'name', 'empty');
    if (licenseId.trim().isEmpty) {
      throw ArgumentError.value(licenseId, 'licenseId', 'empty');
    }
  }

  /// "Wiktionary (via Kaikki.org)", "Tatoeba", "wordfreq", "Noto Emoji".
  final String name;

  /// Dataset version or file names ("enwiktionary-2026-10-01").
  final String version;

  /// What the pack uses it for: `content` (entries, senses, sentences),
  /// `selection` (which Words a pack holds, word frequencies), `audio`,
  /// `media`, `annotations`.
  final String kind;

  /// SPDX-style identifier ("CC-BY-SA-4.0", "CC0-1.0", "PD").
  final String licenseId;

  /// Where the license text is, or empty (public domain).
  final String licenseUrl;

  /// The credit to show.
  final String attribution;

  /// The source's home page, or empty.
  final String sourceUrl;

  /// Pack_Ids that hold this source, sorted; empty for one pack's own list.
  final List<String> packIds;

  /// Identity used to merge the lists of several packs.
  String get key => '$name\u0000$version\u0000$kind\u0000$licenseId';

  DataSource withPacks(List<String> ids) => DataSource(
        name: name,
        version: version,
        kind: kind,
        licenseId: licenseId,
        licenseUrl: licenseUrl,
        attribution: attribution,
        sourceUrl: sourceUrl,
        packIds: ids,
      );

  @override
  bool operator ==(Object other) =>
      other is DataSource &&
      other.key == key &&
      other.licenseUrl == licenseUrl &&
      other.attribution == attribution &&
      other.sourceUrl == sourceUrl &&
      _listEq(other.packIds, packIds);

  @override
  int get hashCode =>
      Object.hash(key, licenseUrl, attribution, sourceUrl, Object.hashAll(packIds));

  @override
  String toString() => 'DataSource($name $version, $kind, $licenseId)';
}

bool _listEq(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

final _cc = RegExp(r'^CC-(BY(?:-(?:SA|NC|ND))*)-(\d\.\d)(?:-([A-Z]{2}))?$');

/// The URL of license [id], or empty when it has none (public domain) or is
/// unknown. Creative Commons licenses map to their deed on
/// creativecommons.org (`CC-BY-2.0-FR` to `/licenses/by/2.0/fr/`).
String licenseUrlFor(String id) {
  final m = _cc.firstMatch(id);
  if (m != null) {
    final port = m[3] == null ? '' : '${m[3]!.toLowerCase()}/';
    return 'https://creativecommons.org/licenses/'
        '${m[1]!.toLowerCase()}/${m[2]}/$port';
  }
  return switch (id) {
    'CC0-1.0' => 'https://creativecommons.org/publicdomain/zero/1.0/',
    'Apache-2.0' => 'https://www.apache.org/licenses/LICENSE-2.0',
    'Unicode-3.0' => 'https://www.unicode.org/license.txt',
    'MIT' => 'https://opensource.org/license/mit',
    _ => '',
  };
}
