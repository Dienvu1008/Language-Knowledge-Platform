import 'package:ai_engine/ai_engine.dart';
import 'package:glados/glados.dart';
import 'package:lexicon_core/lexicon_core.dart';

class _Gate implements AiConsentGate {
  @override
  Future<bool> hasConsent(String providerName) async => true;
}

class _Provider implements AiProviderAdapter {
  _Provider(this.output);
  final Object? output;
  @override
  bool get isCloud => false;
  @override
  String get providerName => 'fake';
  @override
  Future<AiResponse> request(AiRequest request) async =>
      AiResponse(output: output, modelId: 'm-1');
}

/// A generated schema with one conforming and one non-conforming response.
class _Case {
  _Case(this.schema, this.good, this.bad);
  final Map<String, Object?> schema;
  final Object? good;
  final Object? bad;
}

_Case _build(int kind, int a, int b) {
  final key = 'k${a % 5}';
  final n = 1 + a % 4;
  switch (kind) {
    case 0: // string with minLength
      return _Case({'type': 'string', 'minLength': n}, 'x' * (n + b % 3),
          b.isEven ? 'x' * (n - 1) : b);
    case 1: // integer with minimum
      return _Case({'type': 'integer', 'minimum': a}, a + b,
          b.isEven ? a - 1 - b : 'text');
    case 2: // object with required key, no additional properties
      return _Case({
        'type': 'object',
        'required': [key],
        'properties': {
          key: {'type': 'string'},
        },
        'additionalProperties': false,
      }, {
        key: 'v$b'
      }, b % 3 == 0
          ? <String, Object?>{}
          : b % 3 == 1
              ? {key: b}
              : {key: 'v', 'extra': 1});
    case 3: // array of integers with minItems
      return _Case({
        'type': 'array',
        'minItems': n,
        'items': {'type': 'integer'},
      }, List<int>.generate(n + b % 3, (i) => i),
          b.isEven ? List<int>.generate(n - 1, (i) => i) : [...List.filled(n, 1), 'x']);
    case 4: // enum
      final options = ['a$a', 'b$a', 'c$a'];
      return _Case({'enum': options}, options[b % 3], 'z$b');
    default: // boolean
      return _Case({'type': 'boolean'}, b.isEven, 'maybe');
  }
}

void main() {
  final now = DateTime.utc(2024, 1, 2);

  Future<Result<AiContent, LkpError>> run(_Case c, Object? output) =>
      DefaultAiEngine(provider: _Provider(output), consentGate: _Gate(), clock: () => now)
          .generate(const AiRequest(task: 'explain', text: 'hello'),
              outputSchema: c.schema);

  // Feature: language-knowledge-platform, Property 41: AI schema validation gate
  // **Validates: Requirements 14.4, 14.5**
  Glados3<int, int, int>(any.intInRange(0, 6), any.intInRange(0, 1000),
          any.intInRange(0, 1000), ExploreConfig(numRuns: 150))
      .test('conforming output yields AiContent; non-conforming yields '
          'AiSchemaValidationError and no content', (kind, a, b) async {
    final c = _build(kind, a, b);

    final ok = await run(c, c.good);
    expect(ok.errorOrNull, isNull);
    expect(ok.valueOrNull, isNotNull);
    expect(ok.valueOrNull!.content, c.good);

    final rejected = await run(c, c.bad);
    expect(rejected.valueOrNull, isNull);
    expect(rejected.errorOrNull, isA<AiSchemaValidationError>());
  });
}
