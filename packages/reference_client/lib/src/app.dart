import 'package:flutter/material.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';

import 'search_screen.dart';

/// Root widget. The SDK is injected so tests can supply their own.
class ReferenceApp extends StatelessWidget {
  const ReferenceApp({super.key, required this.sdk});

  final LexiconSdk sdk;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Language Knowledge Platform',
        theme: ThemeData(useMaterial3: true),
        home: SearchScreen(sdk: sdk),
      );
}
