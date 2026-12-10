import 'dart:io';

import 'package:drift/native.dart';
import 'package:lexicon_data/lexicon_data.dart' show KnowledgeDatabase;
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:test/test.dart';

const _statements = [
  "INSERT INTO language VALUES ('en','English'),('vi','Vietnamese')",
  "INSERT INTO source_record (id, source_name, license_id, attribution_text, language_code, import_timestamp, dataset_version, verification_status, content_origin) VALUES ('src','Wikt','CC-BY-SA-4.0','From Wiktionary, CC BY-SA 4.0','en',1,'1','unverified','imported')",
  "INSERT INTO lexeme VALUES ('lex-run','run','run','en','verb','src')",
  "INSERT INTO word_sense VALUES ('s-run-1','lex-run','to move fast on foot','en',0,'src')",
  "INSERT INTO word_sense VALUES ('s-run-2','lex-run','to operate','en',1,'src')",
  "INSERT INTO lexeme_fts VALUES ('lex-run','run','run')",
  "INSERT INTO lemma_trigram VALUES ('lex-run','run')",
  "INSERT INTO definition_fts VALUES ('s-run-1','to move fast on foot')",
];

/// PM-6 Requirement 5.4: SM-2 stays the default; FSRS is opt-in and keeps
/// existing SM-2 cards on SM-2.
void main() {
  late Directory dir;
  late File kFile;
  late File uFile;
  final t0 = DateTime.utc(2024, 1, 1, 9);

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('sdk_srs');
    kFile = File('${dir.path}/knowledge.db');
    uFile = File('${dir.path}/user.db');
    final db = KnowledgeDatabase(NativeDatabase(kFile));
    for (final s in _statements) {
      await db.customStatement(s);
    }
    await db.close();
  });

  tearDown(() async {
    try {
      await dir.delete(recursive: true);
    } catch (_) {}
  });

  Future<LexiconSdk> open([SrsAlgorithmChoice? choice]) async {
    final b = LexiconSdkBuilder().withClock(() => t0);
    if (choice != null) b.withSrsAlgorithm(choice);
    final r = await b.openFiles(knowledgeDatabase: kFile, userDatabase: uFile);
    expect(r.isSuccess, isTrue, reason: '${r.errorOrNull}');
    return r.valueOrNull!;
  }

  Future<Flashcard> card(LexiconSdk sdk, String senseId) async {
    final item =
        (await sdk.learning.saveWordSense(StableId(senseId))).valueOrNull!;
    return (await sdk.learning.enableFlashcard(item.id)).valueOrNull!;
  }

  test('the default builder schedules with SM-2', () async {
    final sdk = await open();
    addTearDown(sdk.close);
    final c = await card(sdk, 's-run-1');
    expect(c.state.algorithm, 'sm2');
    final out = (await sdk.learning.submitReview(c.id, ReviewRating.good, t0))
        .valueOrNull!;
    expect(out.flashcard.nextReviewTime.difference(t0), const Duration(days: 1));
  });

  test('FSRS creates FSRS cards and keeps SM-2 cards on SM-2', () async {
    final first = await open();
    final old = await card(first, 's-run-1');
    await first.learning.submitReview(old.id, ReviewRating.good, t0);
    await first.close();

    final sdk = await open(SrsAlgorithmChoice.fsrs);
    addTearDown(sdk.close);
    final fresh = await card(sdk, 's-run-2');
    expect(fresh.state.algorithm, 'fsrs');

    final later = t0.add(const Duration(days: 1));
    final oldOut =
        (await sdk.learning.submitReview(old.id, ReviewRating.good, later))
            .valueOrNull!;
    expect(oldOut.flashcard.state.algorithm, 'sm2');
    expect(oldOut.flashcard.nextReviewTime.difference(later),
        const Duration(days: 6));

    final freshOut =
        (await sdk.learning.submitReview(fresh.id, ReviewRating.good, t0))
            .valueOrNull!;
    expect(freshOut.flashcard.nextReviewTime.difference(t0),
        const Duration(minutes: 10));

    final converted = (await sdk.learning.rescheduleFromHistory(old.id))
        .valueOrNull!;
    expect(converted.state.algorithm, 'fsrs');
    expect(fsrsGradeOf(ReviewRating.good), FsrsGrade.good);
  });
}
