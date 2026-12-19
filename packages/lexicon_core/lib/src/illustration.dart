import 'dart:typed_data';

import 'stable_id.dart';

/// A picture of a Lexeme, from a media pack (media design M6, M7): the
/// artwork bytes (SVG for emoji) with the license and credit its source
/// requires. The SDK does not draw it; the app does.
final class Illustration {
  Illustration({
    required this.mediaAssetId,
    required this.lexemeId,
    required this.bytes,
    required this.mediaType,
    required this.licenseId,
    required this.credit,
    required this.sourceReference,
    this.rank = 0,
  }) {
    if (bytes.isEmpty) throw ArgumentError.value(bytes, 'bytes', 'empty');
    if (mediaType.trim().isEmpty) {
      throw ArgumentError.value(mediaType, 'mediaType', 'empty');
    }
    if (licenseId.trim().isEmpty) {
      throw ArgumentError.value(licenseId, 'licenseId', 'empty');
    }
    if (credit.trim().isEmpty) {
      throw ArgumentError.value(credit, 'credit', 'empty');
    }
  }

  /// Identifier of the artwork's `media_asset` row (`noto-emoji:1f415`).
  final String mediaAssetId;
  final StableId lexemeId;
  final Uint8List bytes;

  /// `image/svg+xml` for emoji artwork; a media pack may also hold other
  /// types (for example `video/lottie+json`), which an app may skip.
  final String mediaType;

  /// Order among the pictures of one Lexeme (0 first).
  final int rank;

  /// License identifier ("Apache-2.0", "PD").
  final String licenseId;

  /// The text to show or list with the picture: author, license and source.
  final String credit;

  /// Where the artwork comes from.
  final String sourceReference;
}
