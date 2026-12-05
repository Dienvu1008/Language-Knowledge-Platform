import 'package:unorm_dart/unorm_dart.dart' as unorm;

/// Unicode NFC normalisation (Requirement 4.5). Idempotent.
String nfc(String text) => unorm.nfc(text);

final RegExp _combiningMarks = RegExp(r'\p{M}', unicode: true);

/// Diacritic_Folding form used for the `folded_*` columns: NFD, combining marks
/// removed, `đ` mapped to `d`, lower-cased. Matches Vietnamese text with and
/// without diacritics.
String foldDiacritics(String text) => unorm
    .nfd(text)
    .replaceAll(_combiningMarks, '')
    .replaceAll('đ', 'd')
    .replaceAll('Đ', 'D')
    .toLowerCase();

/// Applies [transform] to every string inside [value], recursing through maps
/// and lists. Non-string leaves are returned unchanged.
Object? mapStrings(Object? value, String Function(String) transform) =>
    switch (value) {
      final String s => transform(s),
      final List<Object?> l => [for (final e in l) mapStrings(e, transform)],
      final Map<String, Object?> m => {
          for (final e in m.entries) transform(e.key): mapStrings(e.value, transform),
        },
      _ => value,
    };
