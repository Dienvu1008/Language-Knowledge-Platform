import 'package:flutter/material.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';

import 'benchmark_screen.dart';
import 'credits_screen.dart';
import 'history_screen.dart';
import 'lexeme_detail_screen.dart';
import 'user_entry_screen.dart';

/// Search screen. Results come from the SDK's local index only; a query with
/// no local match shows "No result" (Requirements 17.4, 17.6, 17.7).
class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    required this.sdk,
    this.showBenchmark = const bool.fromEnvironment('BENCH'),
  });

  final LexiconSdk sdk;

  /// Shows the button of the device benchmark screen.
  final bool showBenchmark;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  List<SearchResult>? _results;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _results = null;
        _error = null;
      });
      return;
    }
    final result = await widget.sdk.search(query.trim());
    if (!mounted) return;
    setState(() {
      switch (result) {
        case Success(:final value):
          _results = value;
          _error = null;
        case Failure(:final error):
          _results = null;
          _error = error.message;
      }
    });
  }

  Future<void> _addWord([String lemma = '']) async {
    final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) =>
            UserEntryScreen(sdk: widget.sdk, initialLemma: lemma)));
    if (saved == true && mounted) await _search(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Search'),
        actions: [
          if (widget.sdk.capability(SdkCapability.userDictionary) ==
              CapabilityStatus.available)
            IconButton(
              key: const Key('add-word'),
              tooltip: 'Add word',
              icon: const Icon(Icons.add),
              onPressed: _addWord,
            ),
          IconButton(
            key: const Key('open-history'),
            tooltip: 'Lookup history',
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => HistoryScreen(sdk: widget.sdk))),
          ),
          // Device benchmark, only in builds with --dart-define=BENCH=true.
          if (widget.showBenchmark)
            IconButton(
              key: const Key('open-benchmark'),
              tooltip: 'Benchmark',
              icon: const Icon(Icons.speed),
              onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                      builder: (_) => BenchmarkScreen(sdk: widget.sdk))),
            ),
          // Credits of the packs, with the license texts behind them.
          IconButton(
            key: const Key('open-licenses'),
            tooltip: 'Credits and licenses',
            icon: const Icon(Icons.info_outline),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => CreditsScreen(sdk: widget.sdk))),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: TextField(
              key: const Key('search-field'),
              controller: _controller,
              decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search), hintText: 'Search'),
              textInputAction: TextInputAction.search,
              onChanged: _search,
              onSubmitted: _search,
            ),
          ),
          if (_error != null) Padding(
            padding: const EdgeInsets.all(8),
            child: Text(_error!, key: const Key('search-error')),
          ),
          if (results != null && results.isEmpty) ...[
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('No result', key: Key('no-result')),
            ),
            if (widget.sdk.capability(SdkCapability.userDictionary) ==
                CapabilityStatus.available)
              TextButton.icon(
                key: const Key('add-word-from-search'),
                icon: const Icon(Icons.add),
                label: Text('Add "${_controller.text.trim()}" to my words'),
                onPressed: () => _addWord(_controller.text.trim()),
              ),
          ],
          if (results != null)
            Expanded(
              child: ListView.builder(
                itemCount: results.length,
                itemBuilder: (context, i) {
                  final r = results[i];
                  return ListTile(
                    key: Key('result-${r.stableId.value}'),
                    title: Text(r.headword),
                    trailing: UserContentIds.isUserContent(r.stableId)
                        ? const Chip(label: Text('My entry'))
                        : null,
                    subtitle: Text(r.gloss),
                    onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                            builder: (_) => LexemeDetailScreen(
                                sdk: widget.sdk, lexemeId: r.lexemeId))),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
