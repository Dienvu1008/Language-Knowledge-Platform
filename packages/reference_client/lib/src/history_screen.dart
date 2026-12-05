import 'package:flutter/material.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';

import 'lexeme_detail_screen.dart';

/// Lookup_History list, newest first (Requirement 17.3). Reads the local
/// User_Database only.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key, required this.sdk});

  final LexiconSdk sdk;

  Future<void> _open(BuildContext context, LookupHistoryEntry e) async {
    final navigator = Navigator.of(context);
    final sense = await sdk.knowledge.getWordSense(e.wordSenseId);
    if (sense case Success(:final value)) {
      navigator.push(MaterialPageRoute<void>(
          builder: (_) =>
              LexemeDetailScreen(sdk: sdk, lexemeId: value.lexemeId)));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Lookup history')),
        body: FutureBuilder<Result<List<LookupHistoryEntry>, LkpError>>(
          future: sdk.learning.getLookupHistory(),
          builder: (context, snap) {
            final result = snap.data;
            if (result == null) {
              return const Center(child: CircularProgressIndicator());
            }
            return switch (result) {
              Failure(:final error) =>
                Center(child: Text(error.message, key: const Key('history-error'))),
              Success(:final value) when value.isEmpty =>
                const Center(child: Text('No history', key: Key('no-history'))),
              Success(:final value) => ListView(
                  children: [
                    for (final e in value)
                      ListTile(
                        key: Key('history-${e.id.value}'),
                        title: Text(e.queryText),
                        subtitle: Text(e.lookedUpAt.toLocal().toString()),
                        onTap: () => _open(context, e),
                      ),
                  ],
                ),
            };
          },
        ),
      );
}
