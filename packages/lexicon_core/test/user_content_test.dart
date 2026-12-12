import 'package:lexicon_core/lexicon_core.dart';
import 'package:test/test.dart';

/// User_Content identifiers and provenance (user-dictionary D3 to D5).
void main() {
  test('new ids carry the prefix, are UUID v4 shaped and differ', () {
    final ids = {for (var i = 0; i < 200; i++) UserContentIds.newId().value};
    expect(ids, hasLength(200));
    final shape = RegExp(
        r'^u-[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$');
    for (final id in ids) {
      expect(id, matches(shape));
    }
  });

  test('dataset ids are not user content', () {
    expect(
        UserContentIds.isUserContent(
            StableId('0c6a112b-c114-5c53-ba8b-a7aeeb7c5979')),
        isFalse);
    expect(UserContentIds.isUserContent(UserContentIds.newId()), isTrue);
  });

  test('source record ids round trip', () {
    final id = UserContentIds.newId();
    final src = UserContentIds.sourceRecordOf(id);
    expect(src.value, startsWith(UserContentIds.sourcePrefix));
    expect(UserContentIds.isUserContent(src), isTrue);
    expect(UserContentIds.recordOfSource(src), id);
    expect(UserContentIds.recordOfSource(StableId('src_1')), isNull);
  });

  test('provenance says the user wrote it', () {
    final p = userContentProvenance(
        languageCode: LanguageCode('en'), createdAt: DateTime.utc(2026, 12, 12));
    expect(p.contentOrigin, ContentOrigin.userCreated);
    expect(p.verificationStatus, VerificationStatus.unverified);
    expect(p.sourceName, userContentSourceName);
    expect(p.licenseId, userContentLicenseId);
    expect(p.attributionText, userContentAttribution);
    expect(p.importTimestamp, DateTime.utc(2026, 12, 12));
  });
}
