import 'package:ai_engine/ai_engine.dart';
import 'package:lexicon_core/lexicon_core.dart';
import 'package:test/test.dart';

class _Gate implements AiConsentGate {
  _Gate(this.granted);
  final bool granted;
  @override
  Future<bool> hasConsent(String providerName) async => granted;
}

class _Provider implements AiProviderAdapter {
  _Provider(this.output, {this.isCloud = false, this.throws = false});
  final Object? output;
  final bool throws;
  int calls = 0;
  @override
  final bool isCloud;
  @override
  String get providerName => 'fake';
  @override
  Future<AiResponse> request(AiRequest request) async {
    calls++;
    if (throws) throw StateError('secret user text');
    return AiResponse(output: output, modelId: 'm-1');
  }
}

const _schema = <String, Object?>{
  'type': 'object',
  'required': ['definition'],
  'properties': {
    'definition': {'type': 'string', 'minLength': 1},
    'score': {'type': 'integer', 'minimum': 0},
  },
  'additionalProperties': false,
};

const _req = AiRequest(task: 'explain', text: 'hello');

void main() {
  final now = DateTime.utc(2024, 1, 2);

  DefaultAiEngine engine(_Provider p, {bool consent = true}) =>
      DefaultAiEngine(provider: p, consentGate: _Gate(consent), clock: () => now);

  test('valid output yields AI-generated, unverified content with metadata', () async {
    final r = await engine(_Provider({'definition': 'a greeting', 'score': 2}))
        .generate(_req, outputSchema: _schema);
    final c = r.valueOrNull!;
    expect(c.contentOrigin, ContentOrigin.aiGenerated);
    expect(c.verificationStatus, VerificationStatus.unverified);
    expect(c.providerName, 'fake');
    expect(c.modelId, 'm-1');
    expect(c.timestamp, now);
    expect(c.content, {'definition': 'a greeting', 'score': 2});
  });

  for (final bad in <Object?>[
    'not an object',
    <String, Object?>{},
    {'definition': 5},
    {'definition': 'x', 'extra': 1},
    {'definition': 'x', 'score': -1},
    {'definition': 'x', 'score': 1.5},
  ]) {
    test('invalid output $bad returns validation error and no content', () async {
      final r = await engine(_Provider(bad)).generate(_req, outputSchema: _schema);
      expect(r.valueOrNull, isNull);
      expect(r.errorOrNull, isA<AiSchemaValidationError>());
    });
  }

  test('cloud provider without consent is rejected and not called', () async {
    final p = _Provider({'definition': 'x'}, isCloud: true);
    final r = await engine(p, consent: false).generate(_req, outputSchema: _schema);
    expect(r.errorOrNull, isA<ConsentRequiredError>());
    expect(p.calls, 0);
  });

  test('cloud provider with consent is called', () async {
    final p = _Provider({'definition': 'x'}, isCloud: true);
    final r = await engine(p).generate(_req, outputSchema: _schema);
    expect(r.isSuccess, isTrue);
    expect(p.calls, 1);
  });

  test('local provider needs no consent', () async {
    final p = _Provider({'definition': 'x'});
    final r = await engine(p, consent: false).generate(_req, outputSchema: _schema);
    expect(r.isSuccess, isTrue);
  });

  test('provider failure maps to ProviderUnavailableError without leaking text', () async {
    final r = await engine(_Provider(null, throws: true))
        .generate(_req, outputSchema: _schema);
    expect(r.errorOrNull, isA<ProviderUnavailableError>());
    expect(r.errorOrNull!.message, isNot(contains('secret')));
  });

  test('validator supports arrays, enum and anyOf', () {
    const s = <String, Object?>{
      'type': 'array',
      'minItems': 1,
      'items': {
        'anyOf': [
          {'enum': ['a', 'b']},
          {'type': 'integer'},
        ]
      },
    };
    expect(validateJsonSchema(['a', 3], s), isEmpty);
    expect(validateJsonSchema(['c'], s), isNotEmpty);
    expect(validateJsonSchema(<Object?>[], s), isNotEmpty);
  });
}
