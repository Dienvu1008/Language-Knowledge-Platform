import 'dart:typed_data';

import 'stable_id.dart';

/// A pronunciation recording of a Lexeme, from an audio pack (pm-2-audio
/// D8, D9): MP3 bytes with the license and credit its source requires.
final class AudioClip {
  AudioClip({
    required this.mediaAssetId,
    required this.lexemeId,
    required this.bytes,
    required this.licenseId,
    required this.credit,
    required this.sourceReference,
    this.region,
    this.durationMs,
    this.mimeType = 'audio/mpeg',
  }) {
    if (bytes.isEmpty) throw ArgumentError.value(bytes, 'bytes', 'empty');
    if (licenseId.trim().isEmpty) {
      throw ArgumentError.value(licenseId, 'licenseId', 'empty');
    }
    if (credit.trim().isEmpty) {
      throw ArgumentError.value(credit, 'credit', 'empty');
    }
  }

  /// Identifier of the clip's `media_asset` row.
  final String mediaAssetId;
  final StableId lexemeId;
  final Uint8List bytes;
  final String mimeType;

  /// Region label of the speaker ("US", "UK", "Hà Nội"), when known.
  final String? region;
  final int? durationMs;

  /// License identifier ("CC-BY-SA-4.0", "CC0-1.0", "PD").
  final String licenseId;

  /// The text to show with the recording: author, license and source.
  final String credit;

  /// Where the recording comes from (its Wikimedia Commons page).
  final String sourceReference;
}
