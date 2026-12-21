// Smoke test: the app starts without any pack and says what is missing
// instead of failing (release-readiness task 1).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';
import 'package:reference_client/reference_client.dart';

void main() {
  testWidgets('starts without packs and shows the search screen',
      (tester) async {
    final sdk = LexiconSdkBuilder().build();
    addTearDown(sdk.close);
    await tester.pumpWidget(ReferenceApp(sdk: sdk));
    await tester.pumpAndSettle();
    expect(find.byType(SearchScreen), findsOneWidget);
    expect(find.byKey(const Key('search-field')), findsOneWidget);
  });
}
