import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';

import 'lookup_sheet.dart';
import 'tappable_text.dart';
import 'user_entry_screen.dart';

/// Everything shown for one sense.
class _SenseData {
  _SenseData(this.sense, this.translations, this.examples, this.attribution);
  final WordSense sense;

  /// Grouped by language in Display_Languages order (german-language 4.5).
  final List<TranslationEntry> translations;
  final List<ExampleSentence> examples;
  final RecordAttribution? attribution;
}

/// A lexeme-level example (e.g. a Tatoeba sentence) with its translations
/// and the credit of each sentence (PM-1 Requirement 6.5).
class _ExampleData {
  _ExampleData(this.example, this.attribution, this.translations);
  final ExampleSentence example;
  final RecordAttribution? attribution;
  final List<(ExampleSentence, RecordAttribution?)> translations;
}

class _LexemeData {
  _LexemeData(this.lexeme, this.pronunciations, this.lexemeTranslations,
      this.senses, this.attribution, this.examples,
      {this.forms = const [],
      this.audio = const [],
      this.pictures = const []});
  final Lexeme lexeme;
  final List<Pronunciation> pronunciations;

  /// Pictures from the media packs; the first SVG is shown with its credit
  /// (media design M8).
  final List<Illustration> pictures;

  /// Recordings from the audio packs; the speaker button plays the first
  /// (pm-2-audio D10).
  final List<AudioClip> audio;

  /// Traditional spellings and romanizations (pinyin) shown under the
  /// headword (chinese-language D1, D3).
  final List<LexemeForm> forms;

  /// Lexeme-level translations and the indirect ones that belong to the
  /// lexeme (german-language D8).
  final List<TranslationEntry> lexemeTranslations;
  final List<_SenseData> senses;
  final RecordAttribution? attribution;
  final List<_ExampleData> examples;
}

/// Lexeme detail screen (Requirements 17.2, 17.3, 17.5). Owns at most one
/// [LookupSession] shown in a single bottom sheet (Requirement 7.7).
class LexemeDetailScreen extends StatefulWidget {
  const LexemeDetailScreen({
    super.key,
    required this.sdk,
    required this.lexemeId,
    this.sessionController,
    this.displayLanguages = defaultDisplayLanguages,
  });

  /// Display_Languages when none is set: Vietnamese, then English.
  static const defaultDisplayLanguages = ['vi', 'en'];

  final LexiconSdk sdk;
  final StableId lexemeId;

  /// Language tags whose translations come first, in this order; a missing
  /// one is filled with indirect translations through English.
  final List<String> displayLanguages;

  /// Optional controller, for tests. Otherwise the screen owns one.
  final LookupSessionController? sessionController;

  @override
  State<LexemeDetailScreen> createState() => _LexemeDetailScreenState();
}

class _LexemeDetailScreenState extends State<LexemeDetailScreen> {
  static int _pageCounter = 0;

  late final String _pageId = 'lexeme:${widget.lexemeId.value}#${_pageCounter++}';
  late final LookupSessionController _controller =
      widget.sessionController ?? LookupSessionController();
  StreamSubscription<OpenFullPageIntent>? _intents;
  Future<Result<_LexemeData, LkpError>>? _load;

  LookupSession get _session => _controller.sessionFor(_pageId);

  @override
  void initState() {
    super.initState();
    _load = _loadData();
    _intents = _controller.intents.listen(_onIntent);
  }

  @override
  void dispose() {
    _intents?.cancel();
    _controller.end(_pageId);
    if (widget.sessionController == null) unawaited(_controller.dispose());
    super.dispose();
  }

  Future<Result<_LexemeData, LkpError>> _loadData() async {
    final k = widget.sdk.knowledge;
    final lexeme = await k.getLexeme(widget.lexemeId);
    if (lexeme case Failure(:final error)) {
      return Failure(error);
    }
    final lx = lexeme.valueOrNull!;
    final senses = (await k.getSenses(lx.id)).valueOrNull ?? const [];
    final display = [
      for (final t in widget.displayLanguages)
        if (LanguageCode.isValid(t)) LanguageCode(t),
    ];
    // Display_Languages first, then the other languages present.
    List<LanguageCode> order(List<Translation> direct) => [
          ...display,
          ...({
            for (final t in direct)
              if (!display.contains(t.targetLanguageCode)) t.targetLanguageCode,
          }.toList()
            ..sort((a, b) => a.tag.compareTo(b.tag))),
        ];
    Future<List<TranslationEntry>> byLanguage(
        List<Translation> direct, StableId? senseId) async {
      final r = await k.getTranslationsByLanguage(lx.id,
          senseId: senseId, languages: order(direct));
      return r.valueOrNull ??
          [for (final t in direct) TranslationEntry.direct(t)];
    }

    final data = <_SenseData>[];
    for (final s in senses) {
      data.add(_SenseData(
        s,
        await byLanguage(
            (await k.getTranslationsOfSense(s.id)).valueOrNull ?? const [],
            s.id),
        (await k.getExamplesOfSense(s.id)).valueOrNull ?? const [],
        (await widget.sdk.attributionForSense(s)).valueOrNull,
      ));
    }
    // Lexeme-level examples; sense examples are already shown per sense.
    final examples = <_ExampleData>[];
    for (final e in (await k.getExamplesOfLexeme(lx.id)).valueOrNull ??
        const <ExampleSentence>[]) {
      if (e.wordSenseId != null) continue;
      final translations = <(ExampleSentence, RecordAttribution?)>[];
      for (final t in (await k.getTranslationsOfExample(e.id)).valueOrNull ??
          const <ExampleSentence>[]) {
        translations.add((
          t,
          (await widget.sdk.attributionForSourceRecord(t.sourceRecordId))
              .valueOrNull,
        ));
      }
      examples.add(_ExampleData(
        e,
        (await widget.sdk.attributionForSourceRecord(e.sourceRecordId))
            .valueOrNull,
        translations,
      ));
    }
    return Success(_LexemeData(
      lx,
      (await k.getPronunciations(lx.id)).valueOrNull ?? const [],
      [
        // Sense translations are shown per sense; a single sense already
        // shows the lexeme's indirect translations.
        for (final e in await byLanguage(
            (await k.getTranslationsOfLexeme(lx.id)).valueOrNull ?? const [],
            null))
          if (e.isIndirect ? senses.length != 1 : e.translation.senseUnknown)
            e,
      ],
      data,
      (await widget.sdk.attributionForLexeme(lx)).valueOrNull,
      examples,
      forms: [
        for (final f in (await k.getForms(lx.id)).valueOrNull ??
            const <LexemeForm>[])
          if (f.kind == LexemeFormKind.traditional ||
              f.kind == LexemeFormKind.romanization)
            f,
      ],
      audio: (await k.getAudioClips(lx.id)).valueOrNull ?? const [],
      pictures: [
        for (final p in (await k.getIllustrations(lx.id)).valueOrNull ??
            const <Illustration>[])
          if (p.mediaType == 'image/svg+xml') p,
      ],
    ));
  }

  // --- Lookup session ---------------------------------------------------

  Future<void> _onLookup(LookupContext context) async {
    final result = await widget.sdk.lookupToken(context.token,
        context.surroundingText, context.sourceLanguage, context);
    if (!mounted) return;
    final value = result.valueOrNull;
    setState(() {
      // A failed lookup is shown as "no result" in the same sheet.
      final lookup = value ??
          LookupResult(
              token: context.token,
              context: context,
              candidates: const [],
              isAmbiguous: false);
      _controller.tap(_pageId, LookupEntry(result: lookup));
    });
    final sense = value?.candidates.firstOrNull?.senses.firstOrNull;
    if (sense != null) {
      unawaited(widget.sdk.learning.recordLookup(
        wordSenseId: sense.id,
        queryText: context.token.text,
        context: HistoryLookupContext(
          token: context.token.text,
          surroundingText: context.surroundingText,
          sourceLanguage: context.sourceLanguage,
          kind: context.kind.name,
        ),
      ));
    }
  }

  void _back() => setState(() => _controller.back(_pageId));
  void _close() => setState(() => _controller.end(_pageId));
  void _select(int i) => setState(() => _controller.selectCandidate(_pageId, i));
  void _openFull() => setState(() => _controller.openInFullPage(_pageId));

  void _onIntent(OpenFullPageIntent intent) {
    if (!mounted) return;
    setState(() {});
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
        builder: (_) =>
            LexemeDetailScreen(
                sdk: widget.sdk,
                lexemeId: intent.stableId,
                displayLanguages: widget.displayLanguages)));
  }

  // --- Actions ----------------------------------------------------------

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _speak(String text, LanguageCode language) async {
    final r = await widget.sdk.speak(text, language);
    if (!mounted) return;
    if (r case Failure(:final error)) _toast(error.message);
  }

  static const _defaultCollection = 'My words';

  /// Saves [sense] and adds it to the "My words" Collection (created when
  /// missing). No dialog is used, so no modal opens over the Lookup sheet.
  Future<void> _save(WordSense sense) async {
    final learning = widget.sdk.learning;
    final saved = await learning.saveWordSense(sense.id);
    if (saved case Failure(:final error)) {
      if (mounted) _toast(error.message);
      return;
    }
    final collections = (await learning.listCollections()).valueOrNull ?? [];
    Collection? target;
    for (final c in collections) {
      if (c.name == _defaultCollection) target = c;
    }
    if (target == null) {
      final created = await learning.createCollection(_defaultCollection);
      if (created case Failure(:final error)) {
        if (mounted) _toast(error.message);
        return;
      }
      target = created.valueOrNull;
    }
    final added =
        await learning.addToCollection(saved.valueOrNull!.id, target!.id);
    if (!mounted) return;
    _toast(added.fold(
        (_) => 'Saved to "$_defaultCollection"', (e) => e.message));
  }

  // --- User dictionary ---------------------------------------------------

  static bool _isUser(StableId id) => UserContentIds.isUserContent(id);

  // Wiktionary IPA comes with its own delimiters (`/.../` phonemic,
  // `[...]` phonetic); others get slashes.
  static String _delimitedIpa(String ipa) {
    final t = ipa.trim();
    final delimited = (t.startsWith('/') && t.endsWith('/')) ||
        (t.startsWith('[') && t.endsWith(']'));
    return delimited && t.length > 1 ? t : '/$t/';
  }

  bool get _hasUserDictionary =>
      widget.sdk.capability(SdkCapability.userDictionary) ==
      CapabilityStatus.available;

  void _reload() {
    final load = _loadData();
    setState(() {
      _load = load;
    });
  }

  Future<void> _editMeaning({Lexeme? lexeme, WordSense? sense}) async {
    final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) =>
            UserEntryScreen(sdk: widget.sdk, lexeme: lexeme, sense: sense)));
    if (saved == true && mounted) _reload();
  }

  Future<void> _deleteSense(WordSense sense) async {
    final r = await widget.sdk.userDictionary.deleteSense(sense.id);
    if (!mounted) return;
    if (r case Failure(:final error)) {
      _toast(error.message);
    } else {
      _reload();
    }
  }

  Future<void> _deleteEntry() async {
    final r = await widget.sdk.userDictionary.deleteEntry(widget.lexemeId);
    if (!mounted) return;
    if (r case Failure(:final error)) {
      _toast(error.message);
    } else {
      Navigator.of(context).pop();
    }
  }

  // --- UI ----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final session = _session;
    return PopScope(
      canPop: !session.isActive,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Entry'), actions: [
          if (_isUser(widget.lexemeId))
            IconButton(
              key: const Key('delete-entry'),
              tooltip: 'Delete my entry',
              icon: const Icon(Icons.delete_outline),
              onPressed: _deleteEntry,
            ),
        ]),
        body: FutureBuilder<Result<_LexemeData, LkpError>>(
          future: _load,
          builder: (context, snap) {
            final result = snap.data;
            if (result == null) {
              return const Center(child: CircularProgressIndicator());
            }
            return switch (result) {
              Failure(:final error) =>
                Center(child: Text(error.message, key: const Key('no-result'))),
              Success(:final value) => _buildEntry(value),
            };
          },
        ),
        bottomSheet: session.isActive
            ? LookupSheet(
                sdk: widget.sdk,
                session: session,
                onLookup: _onLookup,
                onBack: _back,
                onClose: _close,
                onOpenFullPage: _openFull,
                onSelectCandidate: _select,
              )
            : null,
      ),
    );
  }

  Widget _attributionText(RecordAttribution? a, {Key? key}) {
    if (a == null) return const SizedBox.shrink();
    return Padding(
      key: key,
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        'Source: ${a.sourceName} · License: ${a.licenseId}\n${a.text}',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }

  /// Pinyin and the Traditional spelling under a Chinese headword.
  List<Widget> _spellings(List<LexemeForm> forms, TextTheme textTheme) {
    String join(LexemeFormKind kind) => {
          for (final f in forms)
            if (f.kind == kind) f.formText,
        }.join(', ');
    final pinyin = join(LexemeFormKind.romanization);
    final traditional = join(LexemeFormKind.traditional);
    return [
      if (pinyin.isNotEmpty)
        Text(pinyin,
            key: const Key('romanization'), style: textTheme.titleMedium),
      if (traditional.isNotEmpty)
        Text('Traditional: $traditional', key: const Key('traditional')),
    ];
  }

  Widget _buildEntry(_LexemeData d) {
    final lx = d.lexeme;
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              // CC-CEDICT gives no part of speech ('unknown').
              child: Text(
                  lx.partOfSpeech == 'unknown'
                      ? lx.lemma
                      : '${lx.lemma} (${lx.partOfSpeech})',
                  key: const Key('headword'),
                  style: textTheme.headlineSmall),
            ),
            if (_isUser(lx.id))
              const Chip(key: Key('user-entry-badge'), label: Text('My entry')),
            IconButton(
              key: const Key('speak-headword'),
              tooltip: 'Play pronunciation',
              icon: const Icon(Icons.volume_up),
              onPressed: () => _speak(lx.lemma, lx.languageCode),
            ),
          ],
        ),
        ..._spellings(d.forms, textTheme),
        // The first picture of a media pack, with its credit.
        if (d.pictures.isNotEmpty) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: SvgPicture.memory(d.pictures.first.bytes,
                key: const Key('illustration'),
                width: 96,
                height: 96,
                semanticsLabel: lx.lemma),
          ),
          Text('Picture: ${d.pictures.first.credit}',
              key: const Key('illustration-credit'),
              style: textTheme.bodySmall),
        ],
        // The recording the speaker button plays, with its required credit.
        if (d.audio.isNotEmpty)
          Text(
              'Audio${d.audio.first.region == null ? '' : ' (${d.audio.first.region})'}: '
              '${d.audio.first.credit}',
              key: const Key('audio-credit'),
              style: textTheme.bodySmall),
        for (final p in d.pronunciations)
          Text(
              '${_delimitedIpa(p.ipa)}'
              '${p.region == null ? '' : ' (${p.region})'}',
              key: Key('pronunciation-${p.id.value}')),
        _translations(d.lexemeTranslations, lx.id),
        _attributionText(d.attribution, key: const Key('lexeme-attribution')),
        const Divider(),
        for (final s in d.senses) _sense(s),
        if (_hasUserDictionary)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const Key('add-meaning'),
              icon: const Icon(Icons.edit_note),
              label: const Text('Add my meaning'),
              onPressed: () => _editMeaning(lexeme: lx),
            ),
          ),
        if (d.examples.isNotEmpty) ...[
          const Divider(),
          Text('Examples',
              key: const Key('examples-heading'), style: textTheme.titleMedium),
          for (final e in d.examples) _lexemeExample(e),
        ],
      ],
    );
  }

  String _credit(RecordAttribution? a) =>
      a == null ? '' : '${a.text} (${a.licenseId})';

  Widget _lexemeExample(_ExampleData e) => Padding(
        key: Key('lexeme-example-${e.example.id.value}'),
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TappableText(
              key: Key('example-${e.example.id.value}'),
              sdk: widget.sdk,
              text: e.example.text,
              language: e.example.languageCode,
              kind: LookupContextKind.example,
              onLookup: _onLookup,
              style: const TextStyle(fontStyle: FontStyle.italic),
            ),
            for (final (t, _) in e.translations)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: TappableText(
                  key: Key('example-translation-${t.id.value}'),
                  sdk: widget.sdk,
                  text: t.text,
                  language: t.languageCode,
                  kind: LookupContextKind.translation,
                  onLookup: _onLookup,
                ),
              ),
            Text(
              [
                _credit(e.attribution),
                for (final (_, a) in e.translations) _credit(a),
              ].where((s) => s.isNotEmpty).join('\n'),
              key: Key('example-attribution-${e.example.id.value}'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      );

  /// [entries] (already in Display_Languages order) under one language
  /// label per language; indirect ones are marked "via English: " and the
  /// English sense.
  Widget _translations(List<TranslationEntry> entries, StableId owner) {
    if (entries.isEmpty) return const SizedBox.shrink();
    final groups = <LanguageCode, List<TranslationEntry>>{};
    for (final e in entries) {
      (groups[e.language] ??= []).add(e);
    }
    final small = Theme.of(context).textTheme.labelSmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final MapEntry(key: language, value: list) in groups.entries)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(language.tag,
                    key: Key('translations-${owner.value}-${language.tag}'),
                    style: small),
                for (final e in list) _translation(e),
              ],
            ),
          ),
      ],
    );
  }

  Widget _translation(TranslationEntry e) {
    final t = e.translation;
    final text = TappableText(
      key: Key('${e.isIndirect ? 'indirect-' : ''}translation-${t.id.value}'),
      sdk: widget.sdk,
      text: t.targetText,
      language: t.targetLanguageCode,
      kind: LookupContextKind.translation,
      onLookup: _onLookup,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: !e.isIndirect
          ? text
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                text,
                Text('via English: ${e.viaSense!.definitionText}',
                    key: Key('via-${t.id.value}'),
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
    );
  }

  Widget _sense(_SenseData s) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: TappableText(
                    key: Key('definition-${s.sense.id.value}'),
                    sdk: widget.sdk,
                    text: s.sense.definitionText,
                    language: s.sense.definitionLanguageCode,
                    kind: LookupContextKind.definition,
                    onLookup: _onLookup,
                  ),
                ),
                IconButton(
                  key: Key('save-${s.sense.id.value}'),
                  tooltip: 'Save to collection',
                  icon: const Icon(Icons.bookmark_add_outlined),
                  onPressed: () => _save(s.sense),
                ),
                if (_isUser(s.sense.id)) ...[
                  IconButton(
                    key: Key('edit-sense-${s.sense.id.value}'),
                    tooltip: 'Edit my meaning',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _editMeaning(sense: s.sense),
                  ),
                  IconButton(
                    key: Key('delete-sense-${s.sense.id.value}'),
                    tooltip: 'Delete my meaning',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _deleteSense(s.sense),
                  ),
                ],
              ],
            ),
            if (_isUser(s.sense.id))
              Text('My meaning',
                  key: Key('user-sense-badge-${s.sense.id.value}'),
                  style: Theme.of(context).textTheme.labelSmall),
            _translations(s.translations, s.sense.id),
            for (final e in s.examples)
              Padding(
                padding: const EdgeInsets.only(top: 2, left: 8),
                child: TappableText(
                  key: Key('example-${e.id.value}'),
                  sdk: widget.sdk,
                  text: e.text,
                  language: e.languageCode,
                  kind: LookupContextKind.example,
                  onLookup: _onLookup,
                  style: const TextStyle(fontStyle: FontStyle.italic),
                ),
              ),
            _attributionText(s.attribution,
                key: Key('attribution-${s.sense.id.value}')),
          ],
        ),
      );
}
