import 'package:flutter/material.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';

import 'tappable_text.dart';

/// The content of the single Lookup bottom sheet, bound to one active
/// [LookupSession] (Requirements 7.1-7.5, 7.7, 7.8). It is placed in the
/// page's `Scaffold.bottomSheet`, so nested lookups update this widget and
/// never open another sheet or modal.
class LookupSheet extends StatelessWidget {
  const LookupSheet({
    super.key,
    required this.sdk,
    required this.session,
    required this.onLookup,
    required this.onBack,
    required this.onClose,
    required this.onOpenFullPage,
    required this.onSelectCandidate,
  });

  final LexiconSdk sdk;
  final LookupSession session;
  final ValueChanged<LookupContext> onLookup;
  final VoidCallback onBack;
  final VoidCallback onClose;
  final VoidCallback onOpenFullPage;
  final ValueChanged<int> onSelectCandidate;

  /// "Haus + Tür", "Arbeit + s + Zimmer".
  static String _compound(CompoundSplit split) => [
        for (var i = 0; i < split.parts.length; i++) ...[
          if (i > 0 && split.links[i - 1].isNotEmpty) split.links[i - 1],
          split.parts[i],
        ],
      ].join(' + ');

  /// "house (noun)"; the lemma alone when the source gave no part of
  /// speech (CC-CEDICT's 'unknown').
  static String _label(Lexeme lexeme) => lexeme.partOfSpeech == 'unknown'
      ? lexeme.lemma
      : '${lexeme.lemma} (${lexeme.partOfSpeech})';

  @override
  Widget build(BuildContext context) {
    final entry = session.top;
    if (entry == null) return const SizedBox.shrink();
    final selected = entry.selectedCandidate;
    return Material(
      key: const Key('lookup-sheet'),
      elevation: 8,
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton(
                  key: const Key('lookup-back'),
                  tooltip: 'Back',
                  icon: const Icon(Icons.arrow_back),
                  onPressed: onBack,
                ),
                Expanded(
                  child: Text(entry.context.token.text,
                      key: const Key('lookup-token'),
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                IconButton(
                  key: const Key('lookup-open-full'),
                  tooltip: 'Open full page',
                  icon: const Icon(Icons.open_in_full),
                  onPressed: selected == null ? null : onOpenFullPage,
                ),
                IconButton(
                  key: const Key('lookup-close'),
                  tooltip: 'Close',
                  icon: const Icon(Icons.close),
                  onPressed: onClose,
                ),
              ],
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  if (selected == null)
                    const Text('No result', key: Key('lookup-no-result'))
                  else ...[
                    if (entry.result.compound case final split?)
                      Text(
                          '${entry.context.token.text} = '
                          '${_compound(split)}',
                          key: const Key('lookup-compound')),
                    if (selected.matchKind == LookupMatchKind.separableVerb)
                      Text('Separable verb',
                          key: const Key('lookup-separable'),
                          style: Theme.of(context).textTheme.labelSmall),
                    if (selected.matchKind == LookupMatchKind.characterPart)
                      Text('Character of ${entry.context.token.text}',
                          key: const Key('lookup-character'),
                          style: Theme.of(context).textTheme.labelSmall),
                    if (entry.candidates.length > 1)
                      Wrap(
                        spacing: 8,
                        children: [
                          for (var i = 0; i < entry.candidates.length; i++)
                            ChoiceChip(
                              key: Key('candidate-$i'),
                              label: Text(_label(entry.candidates[i].lexeme)),
                              selected: i == entry.selectedCandidateIndex,
                              onSelected: (_) => onSelectCandidate(i),
                            ),
                        ],
                      ),
                    Text(_label(selected.lexeme),
                        key: const Key('lookup-lemma'),
                        style: Theme.of(context).textTheme.titleSmall),
                    for (final s in selected.senses)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: TappableText(
                          sdk: sdk,
                          text: s.definitionText,
                          language: s.definitionLanguageCode,
                          kind: LookupContextKind.definition,
                          onLookup: onLookup,
                        ),
                      ),
                  ],
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
