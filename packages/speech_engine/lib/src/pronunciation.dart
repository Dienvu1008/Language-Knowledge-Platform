import 'dart:typed_data';

import 'package:lexicon_core/lexicon_core.dart';

/// Result fields of a pronunciation assessment (Requirement 10.4). Scores are
/// in 0.0..1.0.
final class PronunciationAssessment {
  const PronunciationAssessment({
    required this.phoneme,
    required this.vowelAndConsonant,
    required this.syllable,
    required this.wordStress,
    required this.sentenceStress,
    required this.rhythm,
    required this.intonation,
    required this.fluency,
  });

  final double phoneme;
  final double vowelAndConsonant;
  final double syllable;
  final double wordStress;
  final double sentenceStress;
  final double rhythm;
  final double intonation;
  final double fluency;
}

/// Pronunciation assessment capability, separate from [AsrService]
/// (Requirement 10.1).
///
/// The input is audio plus the reference text. It takes no ASR confidence,
/// and no API derives a score from it (Requirement 10.5). The MVP ships no
/// production implementation (Requirement 10.7); with none registered the
/// capability is unavailable (Requirement 10.6).
abstract interface class PronunciationAssessor {
  Future<Result<PronunciationAssessment, LkpError>> assess({
    required Uint8List audio,
    required String referenceText,
    required LanguageCode languageCode,
  });
}
