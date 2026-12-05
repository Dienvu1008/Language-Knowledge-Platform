// Offline tests (Requirements 18.6, 5.11, 17.4, 14.1): search, lookup, native
// TTS, save and history run with every network entry point blocked.
import 'dart:async';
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
  "INSERT INTO lexeme_fts VALUES ('lex-run','run','run')",
  "INSERT INTO lemma_trigram VALUES ('lex-run','run')",
  "INSERT INTO definition_fts VALUES ('s-run-1','to move fast on foot')",
];

Future<void> _buildKnowledgeFile(File file) async {
  final db = KnowledgeDatabase(NativeDatabase(file));
  for (final s in _statements) {
    await db.customStatement(s);
  }
  await db.close();
}

/// Records every network attempt and refuses it.
class _NetworkGuard {
  final List<String> attempts = [];

  Never _block(String what) {
    attempts.add(what);
    throw SocketException('Network blocked in offline test: $what');
  }

  Future<T> run<T>(Future<T> Function() body) => HttpOverrides.runWithHttpOverrides(
        () => IOOverrides.runZoned(
          body,
          socketConnect: (host, port, {sourceAddress, sourcePort = 0, timeout}) =>
              _block('Socket.connect $host:$port'),
          socketStartConnect: (host, port, {sourceAddress, sourcePort = 0}) =>
              _block('Socket.startConnect $host:$port'),
          serverSocketBind: (address, port,
                  {backlog = 0, v6Only = false, shared = false}) =>
              _block('ServerSocket.bind $address:$port'),
        ),
        _BlockedHttpOverrides(this),
      );
}

class _BlockedHttpOverrides extends HttpOverrides {
  _BlockedHttpOverrides(this.guard);
  final _NetworkGuard guard;

  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      guard._block('HttpClient created');

  @override
  String findProxyFromEnvironment(Uri url, Map<String, String>? environment) =>
      guard._block('proxy lookup $url');
}

class _FakeNativeTts implements NativeOsTtsProvider {
  final List<String> spoken = [];

  @override
  String get name => 'fake-native';
  @override
  bool get isCloud => false;
  @override
  bool get isEnabled => true;
  @override
  Future<bool> canSpeak(String text, LanguageCode language) async => true;
  @override
  Future<Result<void, LkpError>> speak(String text, LanguageCode language,
      {String? voiceId, double? rate}) async {
    spoken.add(text);
    return const Success(null);
  }

  @override
  Future<List<Voice>> listVoices(LanguageCode language) async => [
        Voice(
            id: 'v1',
            name: 'Voice 1',
            language: language,
            providerName: 'fake-native')
      ];
}

void main() {
  late Directory dir;
  final en = LanguageCode('en');

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('sdk_offline');
    await _buildKnowledgeFile(File('${dir.path}/knowledge.db'));
  });

  tearDown(() async {
    try {
      await dir.delete(recursive: true);
    } catch (_) {}
  });

  test('the guard really blocks sockets and HTTP', () async {
    final guard = _NetworkGuard();
    await guard.run(() async {
      expect(() => Socket.connect('127.0.0.1', 9),
          throwsA(isA<SocketException>()));
      expect(() => HttpClient(), throwsA(isA<SocketException>()));
    });
    expect(guard.attempts, hasLength(2));
  });

  test('search, lookup, native TTS, save and history work with no network',
      () async {
    final guard = _NetworkGuard();
    final tts = _FakeNativeTts();

    await guard.run(() async {
      final opened = await LexiconSdkBuilder()
          .withTtsProviders(native: tts)
          .openFiles(
              knowledgeDatabase: File('${dir.path}/knowledge.db'),
              userDatabase: File('${dir.path}/user.db'));
      expect(opened.isSuccess, isTrue, reason: '${opened.errorOrNull}');
      final sdk = opened.valueOrNull!;

      // Search (18.6, 5.11).
      final found = await sdk.search('run');
      expect(found.valueOrNull!.first.headword, 'run');

      // Lookup (18.6, 17.4).
      final token = (await sdk.tokenize('I run daily', en))
          .valueOrNull!
          .firstWhere((t) => t.text == 'run');
      final ctx = LookupContext(
          token: token,
          surroundingText: 'I run daily',
          sourceLanguage: en,
          kind: LookupContextKind.example);
      final look = await sdk.lookupToken(token, 'I run daily', en, ctx);
      expect(look.valueOrNull!.candidates.single.lexeme.lemma, 'run');

      // Absent records yield a no-result outcome, not a network fallback.
      final absent = await sdk.search('zzzzqqq');
      expect(absent.isSuccess, isTrue);
      expect(absent.valueOrNull, isEmpty);

      // Native TTS (18.6).
      final spoken = await sdk.speak('run', en);
      expect(spoken.valueOrNull!.source, TtsSource.nativeOs);
      expect(tts.spoken, ['run']);

      // Save (18.6).
      expect((await sdk.learning.saveWordSense(StableId('s-run-1'))).isSuccess,
          isTrue);
      expect((await sdk.learning.listSavedItems()).valueOrNull, hasLength(1));

      // History (18.6).
      expect((await sdk.learning.setLookupHistoryEnabled(true)).isSuccess,
          isTrue);
      final rec = await sdk.learning.recordLookup(
          wordSenseId: StableId('s-run-1'),
          queryText: 'run',
          context: HistoryLookupContext(
              token: 'run',
              surroundingText: 'I run daily',
              sourceLanguage: en,
              kind: 'example'));
      expect(rec.isSuccess, isTrue, reason: '${rec.errorOrNull}');
      expect((await sdk.learning.getLookupHistory()).valueOrNull, hasLength(1));

      // AI is not registered; the request fails locally without any call (14.1).
      final ai = await sdk.generateAi(const AiRequest(task: 't', text: 'x'),
          outputSchema: <String, Object?>{'type': 'object'});
      expect(ai.errorOrNull, isA<CapabilityUnavailableError>());

      await sdk.close();
    });

    expect(guard.attempts, isEmpty, reason: 'network attempts: ${guard.attempts}');
  });
}
