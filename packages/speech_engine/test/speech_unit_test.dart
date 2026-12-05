import 'dart:io';
import 'dart:typed_data';

import 'package:lexicon_core/lexicon_core.dart';
import 'package:speech_engine/speech_engine.dart';
import 'package:test/test.dart';

/// Configurable mock provider recording every interaction.
class MockProvider
    implements LocalAudioAssetProvider, NativeOsTtsProvider, TtsProvider {
  MockProvider(
    this.name, {
    this.isCloud = false,
    this.isEnabled = true,
    this.available = true,
    this.result,
    this.throws = false,
    this.voices = const [],
    this.throwsOnListVoices = false,
  });

  @override
  final String name;
  @override
  final bool isCloud;
  @override
  final bool isEnabled;
  final bool available;
  final Result<void, LkpError>? result;
  final bool throws;
  final bool throwsOnListVoices;
  final List<Voice> voices;
  final List<({String text, String? voiceId, double? rate})> calls = [];

  @override
  Future<bool> canSpeak(String text, LanguageCode language) async => available;

  @override
  Future<Result<void, LkpError>> speak(String text, LanguageCode language,
      {String? voiceId, double? rate}) async {
    calls.add((text: text, voiceId: voiceId, rate: rate));
    if (throws) throw StateError('boom');
    return result ?? const Success(null);
  }

  @override
  Future<List<Voice>> listVoices(LanguageCode language) async {
    if (throwsOnListVoices) throw StateError('no voices');
    return voices;
  }
}

final en = LanguageCode('en');
final vi = LanguageCode('vi');

Voice voice(String id, String provider, [LanguageCode? l]) =>
    Voice(id: id, name: id, language: l ?? en, providerName: provider);

MockProvider nativeOk([String name = 'native']) =>
    MockProvider(name, voices: [voice('n', name)]);

void main() {
  late InMemoryConsentStore consent;
  setUp(() => consent = InMemoryConsentStore());

  TtsProviderChain chain(MockProvider native,
          {List<MockProvider> local = const [],
          List<MockProvider> optional = const []}) =>
      TtsProviderChain(
        native: native,
        consentStore: consent,
        localAssets: local,
        optionalProviders: optional,
      );

  group('provider chain fallback (9.3)', () {
    test('first available local asset wins; later providers untouched',
        () async {
      final a1 = MockProvider('a1', available: false);
      final a2 = MockProvider('a2');
      final a3 = MockProvider('a3');
      final opt = MockProvider('opt');
      final native = nativeOk();
      final r = await chain(native, local: [a1, a2, a3], optional: [opt])
          .speak('hi', en);
      expect(r.valueOrNull!.providerName, 'a2');
      expect(r.valueOrNull!.source, TtsSource.localAsset);
      for (final p in [a1, a3, opt, native]) {
        expect(p.calls, isEmpty);
      }
    });

    test('failing local asset falls through to the next optional provider',
        () async {
      final local = MockProvider('a',
          result: const Failure(ProviderUnavailableError('x')));
      final o1 = MockProvider('o1', throws: true);
      final o2 = MockProvider('o2');
      final native = nativeOk();
      final r =
          await chain(native, local: [local], optional: [o1, o2]).speak('hi', en);
      expect(r.valueOrNull!.providerName, 'o2');
      expect(r.valueOrNull!.source, TtsSource.optionalProvider);
      expect(native.calls, isEmpty);
    });

    test('every provider failing ends at native', () async {
      final native = nativeOk();
      final r = await chain(native, local: [
        MockProvider('a', throws: true)
      ], optional: [
        MockProvider('o',
            result: const Failure(ProviderUnavailableError('x')))
      ]).speak('hi', en);
      expect(r.valueOrNull!.source, TtsSource.nativeOs);
      expect(native.calls.single.text, 'hi');
    });

    test('voiceId and rate are forwarded to the serving provider', () async {
      final opt = MockProvider('o');
      await chain(nativeOk(), optional: [opt])
          .speak('hi', en, voiceId: 'v1', rate: 0.5);
      expect(opt.calls.single.voiceId, 'v1');
      expect(opt.calls.single.rate, 0.5);
    });

    test('native failure result is returned as the error', () async {
      final native = MockProvider('native',
          voices: [voice('n', 'native')],
          result: const Failure(ProviderUnavailableError('tts down')));
      final r = await chain(native).speak('hi', en);
      expect(r.errorOrNull, isA<ProviderUnavailableError>());
    });

    test('native throwing yields ProviderUnavailableError', () async {
      final native =
          MockProvider('native', voices: [voice('n', 'native')], throws: true);
      expect((await chain(native).speak('hi', en)).errorOrNull,
          isA<ProviderUnavailableError>());
      final broken = MockProvider('native', throwsOnListVoices: true);
      expect((await chain(broken).speak('hi', en)).errorOrNull,
          isA<ProviderUnavailableError>());
    });

    test('invalid rates are rejected before any provider is called', () async {
      final opt = MockProvider('o');
      final c = chain(nativeOk(), optional: [opt]);
      for (final rate in [-1.0, double.nan, double.infinity]) {
        expect((await c.speak('hi', en, rate: rate)).errorOrNull,
            isA<ValidationError>());
      }
      expect(opt.calls, isEmpty);
    });

    test('listVoices skips throwing and disabled providers', () async {
      final c = chain(nativeOk(), local: [
        MockProvider('a', throwsOnListVoices: true)
      ], optional: [
        MockProvider('off', isEnabled: false, voices: [voice('x', 'off')]),
        MockProvider('on', voices: [voice('o', 'on')]),
      ]);
      expect((await c.listVoices(en)).map((v) => v.id), ['o', 'n']);
    });
  });

  group('ASR decision table (11.5, 11.6, 11.7)', () {
    test('all eight input combinations', () {
      for (final d in [true, false]) {
        for (final c in [true, false]) {
          for (final g in [true, false]) {
            final r = chooseAsrProvider(
                deviceSupports: d, cloudSupports: c, hasConsent: g);
            if (d) {
              expect(r.valueOrNull, AsrProvider.onDevice, reason: '$d $c $g');
            } else if (!c) {
              expect(r.errorOrNull, isA<ProviderUnavailableError>(),
                  reason: '$d $c $g');
            } else if (!g) {
              expect(r.errorOrNull, isA<ConsentRequiredError>(),
                  reason: '$d $c $g');
            } else {
              expect(r.valueOrNull, AsrProvider.cloud, reason: '$d $c $g');
            }
          }
        }
      }
    });

    test('rejection messages state that no data was sent or why', () {
      final noConsent = chooseAsrProvider(
          deviceSupports: false, cloudSupports: true, hasConsent: false);
      expect(noConsent.errorOrNull!.message, contains('no data was sent'));
      final unsupported = chooseAsrProvider(
          deviceSupports: false, cloudSupports: false, hasConsent: true);
      expect(unsupported.errorOrNull!.message, contains('language'));
    });

    test('consent from the store drives the decision', () async {
      Future<Result<AsrProvider, LkpError>> decide() async =>
          chooseAsrProvider(
              deviceSupports: false,
              cloudSupports: true,
              hasConsent: await consent.hasConsent('cloud-asr'));
      expect((await decide()).errorOrNull, isA<ConsentRequiredError>());
      await consent.grant('cloud-asr', DateTime.utc(2024));
      expect((await decide()).valueOrNull, AsrProvider.cloud);
      await consent.withdraw('cloud-asr', DateTime.utc(2024, 2));
      expect((await decide()).errorOrNull, isA<ConsentRequiredError>());
    });
  });

  group('consent records (11.5)', () {
    test('consent is tracked per provider', () async {
      await consent.grant('a', DateTime.utc(2024));
      expect(await consent.hasConsent('a'), isTrue);
      expect(await consent.hasConsent('b'), isFalse);
      expect(await consent.recordFor('b'), isNull);
    });

    test('latest decision wins and replaces the timestamp', () async {
      final t1 = DateTime.utc(2024, 1);
      final t2 = DateTime.utc(2024, 2);
      final t3 = DateTime.utc(2024, 3);
      await consent.grant('p', t1);
      await consent.withdraw('p', t2);
      await consent.grant('p', t3);
      expect(await consent.hasConsent('p'), isTrue);
      expect(await consent.recordFor('p'),
          ConsentRecord(providerName: 'p', granted: true, recordedAt: t3));
    });

    test('withdrawing without a prior grant records a withdrawal', () async {
      final t = DateTime.utc(2024);
      await consent.withdraw('p', t);
      expect(await consent.hasConsent('p'), isFalse);
      expect((await consent.recordFor('p'))!.granted, isFalse);
    });

    test('ConsentRecord equality and hashCode use all fields', () {
      final t = DateTime.utc(2024);
      final a = ConsentRecord(providerName: 'p', granted: true, recordedAt: t);
      expect(a, ConsentRecord(providerName: 'p', granted: true, recordedAt: t));
      expect(a.hashCode,
          ConsentRecord(providerName: 'p', granted: true, recordedAt: t).hashCode);
      expect(a == ConsentRecord(providerName: 'p', granted: false, recordedAt: t),
          isFalse);
      expect(a == ConsentRecord(providerName: 'q', granted: true, recordedAt: t),
          isFalse);
    });

    test('requireCloudConsent names the provider and sends nothing', () async {
      final r = await requireCloudConsent(consent, 'acme');
      expect(r.errorOrNull!.message, contains('acme'));
    });

    test('consent for one cloud provider does not enable another', () async {
      final c1 = MockProvider('c1', isCloud: true);
      final c2 = MockProvider('c2', isCloud: true);
      await consent.grant('c2', DateTime.utc(2024));
      final r = await chain(nativeOk(), optional: [c1, c2]).speak('hi', en);
      expect(r.valueOrNull!.providerName, 'c2');
      expect(c1.calls, isEmpty);
    });

    test('non-cloud optional provider needs no consent', () async {
      final o = MockProvider('o');
      final r = await chain(nativeOk(), optional: [o]).speak('hi', en);
      expect(r.valueOrNull!.providerName, 'o');
    });
  });

  group('audio discard default (11.1)', () {
    final audio = Uint8List.fromList([9, 8, 7]);
    final now = DateTime.utc(2024, 5, 1);

    test('retention is off by default and nothing is stored', () async {
      final store = InMemoryRecordingStore();
      final policy = AudioPrivacyPolicy(store: store);
      expect(policy.retentionEnabled, isFalse);
      for (var i = 0; i < 3; i++) {
        expect(await policy.onProcessingComplete(audio, en, now), isNull);
      }
      expect(await store.list(), isEmpty);
    });

    test('default policy never creates files on disk', () async {
      final dir = Directory.systemTemp.createTempSync('discard');
      addTearDown(() => dir.deleteSync(recursive: true));
      final target = Directory('${dir.path}/r');
      final policy = AudioPrivacyPolicy(store: FileRecordingStore(target));
      await policy.onProcessingComplete(audio, en, now);
      expect(target.existsSync(), isFalse);
    });

    test('retention can be toggled; audio before enabling stays discarded',
        () async {
      final store = InMemoryRecordingStore();
      final policy = AudioPrivacyPolicy(store: store);
      await policy.onProcessingComplete(audio, en, now);
      policy.retentionEnabled = true;
      final kept = await policy.onProcessingComplete(audio, vi, now);
      policy.retentionEnabled = false;
      expect(await policy.onProcessingComplete(audio, en, now), isNull);
      final listed = await store.list();
      expect(listed.map((r) => r.id), [kept!.id]);
      expect(listed.single.language, vi);
    });

    test('in-memory store keeps a copy of the audio', () async {
      final store = InMemoryRecordingStore();
      final bytes = Uint8List.fromList([1, 2, 3]);
      final info = (await store.save(bytes, en, now)).valueOrNull!;
      bytes[0] = 99;
      expect((await store.read(info.id)).valueOrNull, [1, 2, 3]);
    });

    test('list is newest first, ties broken by id', () async {
      var n = 0;
      final store = InMemoryRecordingStore(idGenerator: () => 'id${n++}');
      await store.save(audio, en, now); // id0
      await store.save(audio, en, now); // id1, same time
      await store.save(audio, en, now.add(const Duration(days: 1))); // id2
      expect((await store.list()).map((r) => r.id), ['id2', 'id0', 'id1']);
    });

    test('file store survives reopening and ignores corrupt metadata',
        () async {
      final dir = Directory.systemTemp.createTempSync('rec_reopen');
      addTearDown(() => dir.deleteSync(recursive: true));
      final first = FileRecordingStore(dir);
      final a = (await first.save(audio, vi, now)).valueOrNull!;
      File('${dir.path}${Platform.pathSeparator}bad.audio')
          .writeAsBytesSync([1]);
      File('${dir.path}${Platform.pathSeparator}bad.json')
          .writeAsStringSync('not json');

      final reopened = FileRecordingStore(dir);
      expect((await reopened.list()).map((r) => r.id), [a.id]);
      expect((await reopened.read(a.id)).valueOrNull, audio);
    });

    test('file store rejects unsafe ids and path traversal', () async {
      final dir = Directory.systemTemp.createTempSync('rec_unsafe');
      addTearDown(() => dir.deleteSync(recursive: true));
      final store = FileRecordingStore(dir, idGenerator: () => '../evil');
      expect((await store.save(audio, en, now)).errorOrNull,
          isA<ValidationError>());
      expect((await store.read('../x')).errorOrNull, isA<NotFoundError>());
    });

    test('deleting a retained recording removes both files', () async {
      final dir = Directory.systemTemp.createTempSync('rec_delete');
      addTearDown(() => dir.deleteSync(recursive: true));
      final store = FileRecordingStore(dir);
      final policy = AudioPrivacyPolicy(store: store, retentionEnabled: true);
      final info = (await policy.onProcessingComplete(audio, en, now))!;
      expect(dir.listSync(), hasLength(2));
      expect((await policy.deleteRecording(info.id)).isSuccess, isTrue);
      expect(dir.listSync(), isEmpty);
    });
  });

  group('result types', () {
    test('SpeechResult and Voice have value equality', () {
      expect(
          const SpeechResult(
              providerName: 'p', source: TtsSource.nativeOs, voiceId: 'v'),
          const SpeechResult(
              providerName: 'p', source: TtsSource.nativeOs, voiceId: 'v'));
      expect(voice('a', 'p'), voice('a', 'p'));
      expect(voice('a', 'p') == voice('a', 'q'), isFalse);
      expect(voice('a', 'p').hashCode, voice('a', 'p').hashCode);
    });
  });
}
