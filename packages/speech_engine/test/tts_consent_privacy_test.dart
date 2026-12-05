import 'dart:io';
import 'dart:typed_data';

import 'package:lexicon_core/lexicon_core.dart';
import 'package:speech_engine/speech_engine.dart';
import 'package:test/test.dart';

class FakeProvider
    implements LocalAudioAssetProvider, NativeOsTtsProvider, TtsProvider {
  FakeProvider(
    this.name, {
    this.isCloud = false,
    this.isEnabled = true,
    this.available = true,
    this.fails = false,
    this.throws = false,
    this.voices = const [],
  });

  @override
  final String name;
  @override
  final bool isCloud;
  @override
  final bool isEnabled;
  final bool available;
  final bool fails;
  final bool throws;
  final List<Voice> voices;
  final List<String> spoken = [];
  int canSpeakCalls = 0;

  @override
  Future<bool> canSpeak(String text, LanguageCode language) async {
    canSpeakCalls++;
    return available;
  }

  @override
  Future<Result<void, LkpError>> speak(String text, LanguageCode language,
      {String? voiceId, double? rate}) async {
    spoken.add(text);
    if (throws) throw StateError('boom');
    if (fails) return const Failure(ProviderUnavailableError('failed'));
    return const Success(null);
  }

  @override
  Future<List<Voice>> listVoices(LanguageCode language) async => voices;
}

final en = LanguageCode('en');
final vi = LanguageCode('vi');

Voice voice(String id, LanguageCode l, String p) =>
    Voice(id: id, name: id, language: l, providerName: p);

void main() {
  late InMemoryConsentStore consent;
  setUp(() => consent = InMemoryConsentStore());

  TtsProviderChain chain(FakeProvider native,
          {List<FakeProvider> local = const [],
          List<FakeProvider> optional = const []}) =>
      TtsProviderChain(
        native: native,
        consentStore: consent,
        localAssets: local,
        optionalProviders: optional,
      );

  group('TtsProviderChain', () {
    test('prefers local asset, then optional, then native', () async {
      final native = FakeProvider('native', voices: [voice('n', en, 'native')]);
      final opt = FakeProvider('opt');
      final local = FakeProvider('asset');
      var r = await chain(native, local: [local], optional: [opt])
          .speak('hi', en);
      expect(r.valueOrNull!.source, TtsSource.localAsset);

      r = await chain(native,
              local: [FakeProvider('asset', available: false)], optional: [opt])
          .speak('hi', en);
      expect(r.valueOrNull!.source, TtsSource.optionalProvider);
      expect(r.valueOrNull!.providerName, 'opt');

      r = await chain(native).speak('hi', en);
      expect(r.valueOrNull!.source, TtsSource.nativeOs);
    });

    test('falls back to native on failure, exception, or unavailability',
        () async {
      for (final bad in [
        FakeProvider('o', fails: true),
        FakeProvider('o', throws: true),
        FakeProvider('o', available: false),
      ]) {
        final native =
            FakeProvider('native', voices: [voice('n', en, 'native')]);
        final r = await chain(native, optional: [bad]).speak('hi', en);
        expect(r.valueOrNull!.source, TtsSource.nativeOs);
        expect(native.spoken, ['hi']);
      }
    });

    test('skips disabled optional providers', () async {
      final opt = FakeProvider('o', isEnabled: false);
      final native = FakeProvider('native', voices: [voice('n', en, 'native')]);
      final r = await chain(native, optional: [opt]).speak('hi', en);
      expect(r.valueOrNull!.source, TtsSource.nativeOs);
      expect(opt.canSpeakCalls, 0);
    });

    test('cloud provider without consent receives no text', () async {
      final cloud = FakeProvider('cloud', isCloud: true);
      final native = FakeProvider('native', voices: [voice('n', en, 'native')]);
      final c = chain(native, optional: [cloud]);

      var r = await c.speak('secret', en);
      expect(r.valueOrNull!.source, TtsSource.nativeOs);
      expect(cloud.spoken, isEmpty);
      expect(cloud.canSpeakCalls, 0);

      await consent.grant('cloud', DateTime.utc(2024));
      r = await c.speak('hello', en);
      expect(r.valueOrNull!.providerName, 'cloud');

      await consent.withdraw('cloud', DateTime.utc(2024, 2));
      cloud.spoken.clear();
      r = await c.speak('again', en);
      expect(r.valueOrNull!.source, TtsSource.nativeOs);
      expect(cloud.spoken, isEmpty);
    });

    test('voice-not-found error names the Language_Code', () async {
      final none = FakeProvider('native');
      final e = (await chain(none).speak('xin chào', vi)).errorOrNull;
      expect(e, isA<NotFoundError>());
      expect(e!.message, contains('vi'));
    });

    test('unknown voice id names the Language_Code', () async {
      final native = FakeProvider('native', voices: [voice('n', en, 'native')]);
      final e =
          (await chain(native).speak('hi', en, voiceId: 'zzz')).errorOrNull;
      expect(e, isA<NotFoundError>());
      expect(e!.message, contains('en'));
    });

    test('rejects empty text and non-positive rate', () async {
      final native = FakeProvider('native', voices: [voice('n', en, 'native')]);
      final c = chain(native);
      expect((await c.speak('  ', en)).errorOrNull, isA<ValidationError>());
      expect((await c.speak('hi', en, rate: 0)).errorOrNull,
          isA<ValidationError>());
      expect((await c.speak('hi', en, rate: 1.5)).isSuccess, isTrue);
    });

    test('listVoices aggregates native and consented providers', () async {
      final native = FakeProvider('native', voices: [voice('n', en, 'native')]);
      final cloud = FakeProvider('cloud',
          isCloud: true, voices: [voice('c', en, 'cloud')]);
      final c = chain(native, optional: [cloud]);
      expect((await c.listVoices(en)).map((v) => v.id), ['n']);
      await consent.grant('cloud', DateTime.utc(2024));
      expect((await c.listVoices(en)).map((v) => v.id), ['c', 'n']);
    });
  });

  group('InMemoryConsentStore', () {
    test('no record means no consent; grant and withdrawal keep timestamp',
        () async {
      expect(await consent.hasConsent('p'), isFalse);
      expect(await consent.recordFor('p'), isNull);
      final t1 = DateTime.utc(2024, 1, 1);
      final t2 = DateTime.utc(2024, 1, 2);
      await consent.grant('p', t1);
      expect(await consent.hasConsent('p'), isTrue);
      await consent.withdraw('p', t2);
      expect(await consent.hasConsent('p'), isFalse);
      expect(await consent.recordFor('p'),
          ConsentRecord(providerName: 'p', granted: false, recordedAt: t2));
    });

    test('requireCloudConsent returns ConsentRequiredError without consent',
        () async {
      expect((await requireCloudConsent(consent, 'p')).errorOrNull,
          isA<ConsentRequiredError>());
      await consent.grant('p', DateTime.utc(2024));
      expect((await requireCloudConsent(consent, 'p')).isSuccess, isTrue);
    });
  });

  group('audio privacy', () {
    final audio = Uint8List.fromList([1, 2, 3]);
    final now = DateTime.utc(2024, 5, 1);

    test('audio is discarded by default', () async {
      final store = InMemoryRecordingStore();
      final policy = AudioPrivacyPolicy(store: store);
      expect(await policy.onProcessingComplete(audio, en, now), isNull);
      expect(await store.list(), isEmpty);
    });

    test('retention stores locally and each recording can be deleted',
        () async {
      final store = InMemoryRecordingStore();
      final policy = AudioPrivacyPolicy(store: store, retentionEnabled: true);
      final a = (await policy.onProcessingComplete(audio, en, now))!;
      final b = (await policy.onProcessingComplete(
          audio, en, now.add(const Duration(minutes: 1))))!;
      expect((await store.list()).map((r) => r.id), [b.id, a.id]);
      expect((await policy.deleteRecording(a.id)).isSuccess, isTrue);
      expect((await store.list()).map((r) => r.id), [b.id]);
      expect((await store.read(b.id)).valueOrNull, audio);
      expect((await policy.deleteRecording(a.id)).errorOrNull,
          isA<NotFoundError>());
    });

    test('file store round trips and deletes per recording', () async {
      final dir = Directory.systemTemp.createTempSync('rec_store');
      addTearDown(() => dir.deleteSync(recursive: true));
      final store = FileRecordingStore(Directory('${dir.path}/r'));
      final a = (await store.save(audio, vi, now)).valueOrNull!;
      final listed = await store.list();
      expect(listed.single.id, a.id);
      expect(listed.single.language, vi);
      expect(listed.single.createdAt, now);
      expect((await store.read(a.id)).valueOrNull, audio);
      expect((await store.delete(a.id)).isSuccess, isTrue);
      expect(await store.list(), isEmpty);
      expect((await store.read(a.id)).errorOrNull, isA<NotFoundError>());
      expect((await store.delete('../x')).errorOrNull, isA<NotFoundError>());
    });
  });
}
