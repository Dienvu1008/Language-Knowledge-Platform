import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:lexicon_core/lexicon_core.dart';

/// Fixed namespace for all Stable_Identifiers (UUID v5). Never change it:
/// doing so changes every identifier in every future Dataset_Release.
const String stableIdNamespace = '6f1c2b84-3d5e-4a7b-9c0d-8e2f1a5b7c93';

/// RFC 4122 UUID version 5 of [name] within [namespace].
String uuidV5(String namespace, String name) {
  final hex = namespace.replaceAll('-', '');
  final ns = [
    for (var i = 0; i < hex.length; i += 2)
      int.parse(hex.substring(i, i + 2), radix: 16),
  ];
  final digest = sha1.convert([...ns, ...utf8.encode(name)]).bytes;
  final b = List<int>.of(digest.sublist(0, 16));
  b[6] = (b[6] & 0x0f) | 0x50;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = [for (final x in b) x.toRadixString(16).padLeft(2, '0')].join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}

/// Deterministic Stable_Identifier for a source record (Requirement 4.9).
///
/// Derived only from the adapter source name, the entity type and the source
/// record key: not from insertion order or the clock. The entity type is part
/// of the name so a Lexeme and a WordSense sharing a source key do not collide.
StableId stableIdFor(String sourceName, String entityType, String sourceRecordKey) =>
    StableId(uuidV5(
        stableIdNamespace, '$sourceName\u0000$entityType\u0000$sourceRecordKey'));
