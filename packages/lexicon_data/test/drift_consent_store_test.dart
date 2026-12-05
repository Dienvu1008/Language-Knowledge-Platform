import 'package:drift/native.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:lexicon_data/lexicon_data.dart';
import 'package:speech_engine/speech_engine.dart';
import 'package:test/test.dart';

void main() {
  late UserDatabase db;
  late DriftConsentStore store;

  setUp(() {
    db = UserDatabase(NativeDatabase.memory());
    store = DriftConsentStore(db);
  });
  tearDown(() => db.close());

  test('no row means no consent', () async {
    expect(await store.hasConsent('cloud'), isFalse);
    expect(await store.recordFor('cloud'), isNull);
  });

  test('grant and withdrawal persist with timestamp and provider name',
      () async {
    final t1 = DateTime.utc(2024, 3, 1, 10);
    final t2 = DateTime.utc(2024, 3, 2, 11);
    await store.grant('cloud', t1);
    expect(await store.hasConsent('cloud'), isTrue);
    expect(await store.recordFor('cloud'),
        ConsentRecord(providerName: 'cloud', granted: true, recordedAt: t1));

    await store.withdraw('cloud', t2);
    expect(await store.hasConsent('cloud'), isFalse);
    expect(await store.recordFor('cloud'),
        ConsentRecord(providerName: 'cloud', granted: false, recordedAt: t2));

    final rows = await db.select(db.consentGrants).get();
    expect(rows, hasLength(1));
    expect(rows.single.providerName, 'cloud');
    expect(rows.single.lastModified.toUtc(), t2);
  });

  test('providers are independent', () async {
    await store.grant('a', DateTime.utc(2024));
    expect(await store.hasConsent('a'), isTrue);
    expect(await store.hasConsent('b'), isFalse);
  });

  test('works as a ConsentStore for the TTS chain gate', () async {
    expect((await requireCloudConsent(store, 'a')).errorOrNull,
        isA<ConsentRequiredError>());
    await store.grant('a', DateTime.utc(2024));
    expect((await requireCloudConsent(store, 'a')).isSuccess, isTrue);
  });
}
