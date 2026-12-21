import 'package:lexicon_core/lexicon_core.dart';
import 'package:test/test.dart';

/// Sources and license URLs (release-readiness R2, R3).
void main() {
  test('license URLs', () {
    expect(licenseUrlFor('CC-BY-SA-4.0'),
        'https://creativecommons.org/licenses/by-sa/4.0/');
    expect(licenseUrlFor('CC-BY-2.0-FR'),
        'https://creativecommons.org/licenses/by/2.0/fr/');
    expect(licenseUrlFor('CC-BY-SA-3.0-US'),
        'https://creativecommons.org/licenses/by-sa/3.0/us/');
    expect(licenseUrlFor('CC0-1.0'),
        'https://creativecommons.org/publicdomain/zero/1.0/');
    expect(licenseUrlFor('Apache-2.0'),
        'https://www.apache.org/licenses/LICENSE-2.0');
    expect(licenseUrlFor('PD'), '');
    expect(licenseUrlFor('Custom'), '');
  });

  test('a source needs a name and a license; the URL follows the license',
      () {
    final s = DataSource(
        name: 'Tatoeba',
        kind: 'content',
        licenseId: 'CC-BY-2.0-FR',
        attribution: 'Sentences from Tatoeba');
    expect(s.licenseUrl, 'https://creativecommons.org/licenses/by/2.0/fr/');
    expect(s.withPacks(['en-core']).packIds, ['en-core']);
    expect(s.withPacks(['en-core']).key, s.key);
    expect(
        () => DataSource(
            name: ' ', kind: 'content', licenseId: 'PD', attribution: ''),
        throwsArgumentError);
    expect(
        () => DataSource(
            name: 'x', kind: 'content', licenseId: '', attribution: ''),
        throwsArgumentError);
  });
}
