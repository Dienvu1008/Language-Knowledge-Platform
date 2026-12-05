import 'package:lexicon_core/lexicon_core.dart';

/// A WordSense the user saved (Requirement 12.1). References the sense by
/// [wordSenseId] and keeps a snapshot of the headword and definition taken at
/// creation time (Requirement 12.8).
final class SavedVocabularyItem {
  const SavedVocabularyItem({
    required this.id,
    required this.wordSenseId,
    required this.headwordSnapshot,
    required this.definitionSnapshot,
    required this.isOrphaned,
    required this.createdAt,
    required this.tags,
    this.note,
  });

  final StableId id;
  final StableId wordSenseId;
  final String headwordSnapshot;
  final String definitionSnapshot;
  final bool isOrphaned;
  final DateTime createdAt;

  /// Tags in ascending alphabetical order.
  final List<String> tags;

  /// Free-text note, or null when none is attached.
  final String? note;
}

/// A named group of saved items (Requirement 12.4).
final class Collection {
  const Collection({
    required this.id,
    required this.name,
    required this.createdAt,
  });

  final StableId id;
  final String name;
  final DateTime createdAt;
}
