/// lexicon_search package entry point.
library;

export 'src/edit_distance.dart' show boundedDamerauLevenshtein;
export 'src/multi_pack_search_engine.dart' show MultiPackSearchEngine;
export 'src/ranking.dart' show rankResults;
export 'src/search_engine.dart' show SearchEngine, KnowledgeSearchEngine;
export 'src/search_result.dart'
    show SearchResult, SearchEntityType, MatchedField, MatchKind;
export 'src/text_folding.dart' show normalizeQuery, foldDiacritics;
export 'src/user_dictionary_search_engine.dart'
    show UserDictionarySearchEngine;
