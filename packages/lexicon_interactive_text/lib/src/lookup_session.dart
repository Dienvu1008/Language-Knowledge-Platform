import 'dart:async';

import 'package:lexicon_core/lexicon_core.dart';

import 'lookup_engine.dart';

/// One entry of a [LookupSession]: the lookup context and result, plus the
/// candidate list and selected candidate for ambiguous results
/// (Requirement 7.8).
final class LookupEntry {
  LookupEntry({required this.result, int selectedCandidateIndex = 0})
      : selectedCandidateIndex = result.candidates.isEmpty
            ? -1
            : selectedCandidateIndex {
    if (result.candidates.isNotEmpty &&
        (selectedCandidateIndex < 0 ||
            selectedCandidateIndex >= result.candidates.length)) {
      throw RangeError.index(selectedCandidateIndex, result.candidates,
          'selectedCandidateIndex');
    }
  }

  final LookupResult result;

  /// Index into [candidates], or -1 when the lookup found nothing.
  final int selectedCandidateIndex;

  LookupContext get context => result.context;
  List<LookupCandidate> get candidates => result.candidates;
  bool get isAmbiguous => result.isAmbiguous;

  LookupCandidate? get selectedCandidate =>
      selectedCandidateIndex < 0 ? null : candidates[selectedCandidateIndex];

  /// Stable_Identifier of the selected Lexeme, or null if not found.
  StableId? get selectedStableId => selectedCandidate?.lexeme.id;

  LookupEntry withSelectedCandidate(int index) =>
      LookupEntry(result: result, selectedCandidateIndex: index);
}

/// Intent to open a dictionary entry as a full page (Requirement 7.5).
final class OpenFullPageIntent {
  const OpenFullPageIntent(this.stableId);
  final StableId stableId;

  @override
  bool operator ==(Object other) =>
      other is OpenFullPageIntent && other.stableId == stableId;

  @override
  int get hashCode => stableId.hashCode;
}

/// Immutable stack of lookup entries backing one bottom sheet
/// (Requirements 7.1-7.4, 7.8). Empty means inactive. No Flutter dependency.
final class LookupSession {
  LookupSession._(List<LookupEntry> entries)
      : entries = List.unmodifiable(entries);

  /// The initial, inactive session.
  LookupSession.empty() : entries = const [];

  /// Entries from bottom (first tapped) to top (current).
  final List<LookupEntry> entries;

  bool get isActive => entries.isNotEmpty;
  int get depth => entries.length;
  LookupEntry? get top => entries.isEmpty ? null : entries.last;

  /// Returns a session with [entry] on top (starts a session if inactive).
  LookupSession push(LookupEntry entry) =>
      LookupSession._([...entries, entry]);

  /// Removes the top entry; with one entry (or none) the session ends.
  LookupSession back() => entries.length > 1
      ? LookupSession._(entries.sublist(0, entries.length - 1))
      : LookupSession.empty();

  /// Replaces the selected candidate of the top entry.
  LookupSession selectCandidate(int index) {
    if (!isActive) throw StateError('No active lookup session');
    return LookupSession._(
        [...entries.sublist(0, entries.length - 1), top!.withSelectedCandidate(index)]);
  }

  /// Navigation intent for the selected entry and the ended session
  /// (Requirement 7.5). Intent is null if the top entry has no candidate.
  (OpenFullPageIntent?, LookupSession) openInFullPage() {
    final id = top?.selectedStableId;
    if (id == null) return (null, this);
    return (OpenFullPageIntent(id), LookupSession.empty());
  }
}

/// Holds at most one active [LookupSession] per dictionary page
/// (Requirement 7.6).
final class LookupSessionController {
  final Map<String, LookupSession> _sessions = {};
  final StreamController<OpenFullPageIntent> _intents =
      StreamController<OpenFullPageIntent>.broadcast();

  /// Navigation intents emitted by [openInFullPage].
  Stream<OpenFullPageIntent> get intents => _intents.stream;

  LookupSession sessionFor(String pageId) =>
      _sessions[pageId] ?? LookupSession.empty();

  bool isActive(String pageId) => sessionFor(pageId).isActive;

  /// Token tapped on [pageId]: starts the page's session, or pushes onto the
  /// existing one (Requirements 7.1, 7.2).
  LookupSession tap(String pageId, LookupEntry entry) =>
      _store(pageId, sessionFor(pageId).push(entry));

  /// Back navigation (Requirements 7.3, 7.4).
  LookupSession back(String pageId) => _store(pageId, sessionFor(pageId).back());

  LookupSession selectCandidate(String pageId, int index) =>
      _store(pageId, sessionFor(pageId).selectCandidate(index));

  /// Emits an intent with the selected Stable_Identifier and ends the session
  /// (Requirement 7.5). Returns null and keeps the session if nothing is
  /// selectable.
  OpenFullPageIntent? openInFullPage(String pageId) {
    final (intent, next) = sessionFor(pageId).openInFullPage();
    if (intent == null) return null;
    _store(pageId, next);
    _intents.add(intent);
    return intent;
  }

  /// Ends the page's session (e.g. page closed).
  void end(String pageId) => _sessions.remove(pageId);

  Future<void> dispose() => _intents.close();

  LookupSession _store(String pageId, LookupSession s) {
    if (s.isActive) {
      _sessions[pageId] = s;
    } else {
      _sessions.remove(pageId);
    }
    return s;
  }
}
