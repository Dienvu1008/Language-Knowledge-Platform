import 'package:lexicon_core/lexicon_core.dart';
import 'package:speech_engine/speech_engine.dart';

/// Plays the recording of a Word from the installed audio packs
/// (pm-2-audio D9): the first slot of the TTS chain (Requirement 9.2). It
/// speaks only text that is a lemma of a language with an audio pack and a
/// clip; any other text, or a failing player, leaves it to the next
/// provider (Requirement 9.3). The app plays the bytes through [play], so
/// the SDK needs no audio package.
final class PackAudioProvider implements LocalAudioAssetProvider {
  PackAudioProvider({
    required this.findLexemes,
    required this.clipsOf,
    required this.languages,
    required this.play,
  });

  /// Lexemes with lemma `text` in `language`.
  final Future<List<Lexeme>> Function(String text, LanguageCode language)
      findLexemes;
  final Future<List<AudioClip>> Function(StableId lexemeId) clipsOf;

  /// Languages with an installed audio pack.
  final Set<LanguageCode> languages;
  final Future<void> Function(AudioClip clip) play;

  /// The clip found by the last [canSpeak], reused by the [speak] that
  /// follows it in the chain.
  (String, LanguageCode, AudioClip?)? _last;

  @override
  String get name => 'pack-audio';

  @override
  bool get isCloud => false;

  @override
  bool get isEnabled => true;

  Future<AudioClip?> _clipFor(String text, LanguageCode language) async {
    final t = text.trim();
    final last = _last;
    if (last != null && last.$1 == t && last.$2 == language) return last.$3;
    AudioClip? found;
    if (languages.contains(language) && t.isNotEmpty) {
      var lexemes = await findLexemes(t, language);
      if (lexemes.isEmpty && t.toLowerCase() != t) {
        lexemes = await findLexemes(t.toLowerCase(), language);
      }
      for (final l in lexemes) {
        final clips = await clipsOf(l.id);
        if (clips.isNotEmpty) {
          found = clips.first;
          break;
        }
      }
    }
    _last = (t, language, found);
    return found;
  }

  @override
  Future<bool> canSpeak(String text, LanguageCode language) async =>
      await _clipFor(text, language) != null;

  @override
  Future<Result<void, LkpError>> speak(String text, LanguageCode language,
      {String? voiceId, double? rate}) async {
    final clip = await _clipFor(text, language);
    if (clip == null) {
      return const Failure(NotFoundError('No recording for this text.'));
    }
    try {
      await play(clip);
      return const Success(null);
    } catch (_) {
      return const Failure(
          ProviderUnavailableError('The audio player failed.'));
    }
  }

  @override
  Future<List<Voice>> listVoices(LanguageCode language) async => const [];
}
