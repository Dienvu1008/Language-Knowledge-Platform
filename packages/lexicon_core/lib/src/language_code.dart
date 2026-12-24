import 'errors.dart';
import 'result.dart';

/// A BCP 47 language tag (Requirement 1.3), e.g. `en`, `vi`, `zh-Hant-TW`.
///
/// Parsing validates the RFC 5646 syntax (language, extlang, script, region,
/// variants, extensions, private use) and canonicalizes case: language lower,
/// script Title, region UPPER. It does not check the IANA registry.
/// Irregular grandfathered tags (e.g. `i-klingon`) are not accepted.
final class LanguageCode {
  const LanguageCode._(this.tag);

  /// Canonical-case tag.
  final String tag;

  static final RegExp _alpha = RegExp(r'^[a-zA-Z]+$');
  static final RegExp _digit = RegExp(r'^[0-9]+$');
  static final RegExp _alnum = RegExp(r'^[a-zA-Z0-9]+$');

  /// Parses [raw], returning a [ValidationError] if it is not well formed.
  static Result<LanguageCode, ValidationError> parse(String raw) {
    final canonical = _canonicalize(raw);
    if (canonical == null) {
      return const Failure(ValidationError(
        'Not a well-formed BCP 47 language tag.',
        field: 'languageCode',
      ));
    }
    return Success(LanguageCode._(canonical));
  }

  /// Like [parse] but throws [ArgumentError]; for trusted constants.
  factory LanguageCode(String raw) => switch (parse(raw)) {
        Success(:final value) => value,
        Failure(:final error) => throw ArgumentError.value(raw, 'raw', error.message),
      };

  /// True if [raw] is a well-formed tag.
  static bool isValid(String raw) => _canonicalize(raw) != null;

  /// Primary language subtag, lowercase.
  String get language => tag.split('-').first;

  static String? _canonicalize(String raw) {
    if (raw.isEmpty) return null;
    final parts = raw.split('-');
    if (parts.any((p) => p.isEmpty || p.length > 8 || !_alnum.hasMatch(p))) {
      return null;
    }
    final out = <String>[];
    var i = 0;

    bool has() => i < parts.length;

    // Language: 2-3 letters (+ up to 3 extlangs), or 4 (reserved) / 5-8 letters.
    final lang = parts[i];
    if (!_alpha.hasMatch(lang) || lang.length < 2) return null;
    out.add(lang.toLowerCase());
    i++;
    if (lang.length <= 3) {
      var ext = 0;
      while (has() && ext < 3 && parts[i].length == 3 && _alpha.hasMatch(parts[i])) {
        out.add(parts[i].toLowerCase());
        i++;
        ext++;
      }
    }
    // Script: 4 letters.
    if (has() && parts[i].length == 4 && _alpha.hasMatch(parts[i])) {
      final s = parts[i];
      out.add(s[0].toUpperCase() + s.substring(1).toLowerCase());
      i++;
    }
    // Region: 2 letters or 3 digits.
    if (has() &&
        ((parts[i].length == 2 && _alpha.hasMatch(parts[i])) ||
            (parts[i].length == 3 && _digit.hasMatch(parts[i])))) {
      out.add(parts[i].toUpperCase());
      i++;
    }
    // Variants: 5-8 alnum, or 4 starting with a digit.
    while (has()) {
      final p = parts[i];
      final isVariant = (p.length >= 5) || (p.length == 4 && _digit.hasMatch(p[0]));
      if (!isVariant) break;
      out.add(p.toLowerCase());
      i++;
    }
    // Extensions: singleton (not x) followed by 1+ subtags of 2-8 chars.
    while (has() && parts[i].length == 1 && parts[i].toLowerCase() != 'x') {
      out.add(parts[i].toLowerCase());
      i++;
      var count = 0;
      while (has() && parts[i].length >= 2) {
        out.add(parts[i].toLowerCase());
        i++;
        count++;
      }
      if (count == 0) return null;
    }
    // Private use: x followed by 1+ subtags of 1-8 chars.
    if (has() && parts[i].toLowerCase() == 'x') {
      out.add('x');
      i++;
      if (!has()) return null;
      while (has()) {
        out.add(parts[i].toLowerCase());
        i++;
      }
    }
    if (has()) return null;
    return out.join('-');
  }

  @override
  bool operator ==(Object other) => other is LanguageCode && other.tag == tag;

  @override
  int get hashCode => tag.hashCode;

  @override
  String toString() => tag;
}

/// Primary language subtags whose words do not inflect. Their packs hold
/// words that combine with a lemma as `inflection` LexemeForms (Vietnamese
/// "cái" is such a form of 919 lexemes in Dataset_Release 2026.12.18), so
/// search does not match those forms and lookup reads them only when nothing
/// else matched (0.10.0).
const Set<String> uninflectedLanguages = {'vi'};
