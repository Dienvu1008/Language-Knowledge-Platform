import 'package:unorm_dart/unorm_dart.dart' as unorm;

final RegExp _combiningMarks = RegExp(r'\p{M}', unicode: true);
final RegExp _spaces = RegExp(r'\s+', unicode: true);

/// Normalizes a user query: NFC, trimmed, inner whitespace collapsed.
String normalizeQuery(String query) =>
    unorm.nfc(query.trim().replaceAll(_spaces, ' '));

/// Diacritic_Folding for queries. MUST produce the same output as the import
/// pipeline's `foldDiacritics` (import_pipeline/lib/src/text_normalization.dart),
/// because the `folded_*` columns are compared against it verbatim. The
/// pipeline cannot be imported here: it is not in this package's allowed
/// dependencies.
String foldDiacritics(String text) => unorm
    .nfd(text)
    .replaceAll(_combiningMarks, '')
    .replaceAll('đ', 'd')
    .replaceAll('Đ', 'D')
    .toLowerCase();
