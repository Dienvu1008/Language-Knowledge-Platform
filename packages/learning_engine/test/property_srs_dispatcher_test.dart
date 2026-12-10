import 'package:glados/glados.dart';
import 'package:learning_engine/learning_engine.dart';

import 'support/srs_checks.dart';

void main() {
  final start = DateTime.utc(2024, 1, 1);
  SrsDispatcher dispatcher() => SrsDispatcher(
      defaultAlgorithm: FsrsAlgorithm(), others: const [Sm2Algorithm()]);

  // Feature: pm-6-fsrs, Property F7: the dispatcher keeps SM-2 cards on SM-2
  // **Validates: PM-6 Requirement 5.2**
  Glados3(any.listWithLengthInRange(0, 12, any.intInRange(0, 6)),
          any.listWithLengthInRange(1, 8, any.intInRange(1, 60 * 24 * 40)),
          any.intInRange(0, 6),
          ExploreConfig(numRuns: 150))
      .test('dispatcher equals Sm2Algorithm on SM-2 states', (rs, gs, next) {
    const sm2 = Sm2Algorithm();
    final (state, t) = reachState(sm2, rs, gs, start);
    final now = t.add(Duration(minutes: gs.first));
    final rating = ReviewRating.fromValue(next % 6);
    expect(dispatcher().schedule(state, rating, now),
        sm2.schedule(state, rating, now));
  });

  test('new cards use the default algorithm', () {
    expect(dispatcher().initial(), FsrsAlgorithm().initial());
    expect(
        SrsDispatcher(defaultAlgorithm: const Sm2Algorithm()).initial(),
        const Sm2Algorithm().initial());
  });

  test('FSRS states go to FSRS', () {
    final fsrs = FsrsAlgorithm();
    final s = fsrs.initial();
    expect(dispatcher().schedule(s, ReviewRating.good, start),
        fsrs.schedule(s, ReviewRating.good, start));
  });

  test('an unknown discriminator is an ArgumentError', () {
    const other = SrsState(
        algorithm: 'leitner', repetitions: 0, easeFactor: 0, intervalDays: 0);
    expect(() => dispatcher().schedule(other, ReviewRating.good, start),
        throwsArgumentError);
    expect(dispatcher().algorithmIds, unorderedEquals(['fsrs', 'sm2']));
  });
}
