/// A JSON Schema document as a decoded JSON object.
typedef JsonSchema = Map<String, Object?>;

/// Minimal in-house JSON Schema validator (avoids a third-party dependency).
///
/// Supported keywords: `type` (string or list), `enum`, `const`, `properties`,
/// `required`, `additionalProperties` (bool or schema), `items`, `minItems`,
/// `maxItems`, `minLength`, `maxLength`, `pattern`, `minimum`, `maximum`,
/// `anyOf`, `oneOf`, `allOf`. Unknown keywords are ignored.
///
/// Returns a list of violation messages (empty when valid). Messages contain
/// only JSON paths and keyword names, never the validated values, so no user
/// text leaks into errors or logs (Requirement 18.11).
List<String> validateJsonSchema(Object? value, JsonSchema schema) {
  final errors = <String>[];
  _validate(value, schema, r'$', errors);
  return errors;
}

bool _isType(Object? v, String type) => switch (type) {
      'object' => v is Map,
      'array' => v is List,
      'string' => v is String,
      'boolean' => v is bool,
      'null' => v == null,
      'integer' => v is int || (v is double && v.isFinite && v == v.truncate()),
      'number' => v is num,
      _ => false,
    };

void _validate(Object? v, JsonSchema s, String path, List<String> errors) {
  final type = s['type'];
  if (type is String) {
    if (!_isType(v, type)) errors.add('$path: expected type $type');
  } else if (type is List) {
    if (!type.any((t) => t is String && _isType(v, t))) {
      errors.add('$path: type not in allowed types');
    }
  }

  if (s.containsKey('const') && !_deepEquals(v, s['const'])) {
    errors.add('$path: does not match const');
  }
  final en = s['enum'];
  if (en is List && !en.any((e) => _deepEquals(v, e))) {
    errors.add('$path: not one of enum values');
  }

  if (v is String) {
    final minL = s['minLength'];
    final maxL = s['maxLength'];
    final pattern = s['pattern'];
    final len = v.runes.length;
    if (minL is int && len < minL) errors.add('$path: shorter than minLength');
    if (maxL is int && len > maxL) errors.add('$path: longer than maxLength');
    if (pattern is String && !RegExp(pattern).hasMatch(v)) {
      errors.add('$path: does not match pattern');
    }
  }

  if (v is num) {
    final min = s['minimum'];
    final max = s['maximum'];
    if (min is num && v < min) errors.add('$path: below minimum');
    if (max is num && v > max) errors.add('$path: above maximum');
  }

  if (v is List) {
    final minI = s['minItems'];
    final maxI = s['maxItems'];
    if (minI is int && v.length < minI) errors.add('$path: fewer than minItems');
    if (maxI is int && v.length > maxI) errors.add('$path: more than maxItems');
    final items = s['items'];
    if (items is Map<String, Object?>) {
      for (var i = 0; i < v.length; i++) {
        _validate(v[i], items, '$path[$i]', errors);
      }
    }
  }

  if (v is Map) {
    final required = s['required'];
    if (required is List) {
      for (final r in required) {
        if (r is String && !v.containsKey(r)) {
          errors.add('$path.$r: required property missing');
        }
      }
    }
    final props = s['properties'];
    final propMap = props is Map ? props : const <Object?, Object?>{};
    for (final entry in propMap.entries) {
      final key = entry.key;
      final sub = entry.value;
      if (key is String && sub is Map<String, Object?> && v.containsKey(key)) {
        _validate(v[key], sub, '$path.$key', errors);
      }
    }
    final additional = s['additionalProperties'];
    for (final key in v.keys) {
      if (propMap.containsKey(key)) continue;
      if (additional == false) {
        errors.add('$path.$key: additional property not allowed');
      } else if (additional is Map<String, Object?>) {
        _validate(v[key], additional, '$path.$key', errors);
      }
    }
  }

  final allOf = s['allOf'];
  if (allOf is List) {
    for (final sub in allOf) {
      if (sub is Map<String, Object?>) _validate(v, sub, path, errors);
    }
  }
  final anyOf = s['anyOf'];
  if (anyOf is List) {
    final n = _matching(v, anyOf, path);
    if (n < 1) errors.add('$path: matches none of anyOf');
  }
  final oneOf = s['oneOf'];
  if (oneOf is List) {
    final n = _matching(v, oneOf, path);
    if (n != 1) errors.add('$path: must match exactly one of oneOf');
  }
}

int _matching(Object? v, List<Object?> schemas, String path) {
  var n = 0;
  for (final sub in schemas) {
    if (sub is Map<String, Object?>) {
      final e = <String>[];
      _validate(v, sub, path, e);
      if (e.isEmpty) n++;
    }
  }
  return n;
}

bool _deepEquals(Object? a, Object? b) {
  if (a is num && b is num) return a == b;
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!_deepEquals(a[i], b[i])) return false;
    }
    return true;
  }
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    for (final k in a.keys) {
      if (!b.containsKey(k) || !_deepEquals(a[k], b[k])) return false;
    }
    return true;
  }
  return a == b;
}
