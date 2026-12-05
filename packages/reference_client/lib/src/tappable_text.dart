import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';

/// Text whose tokens (as produced by the SDK tokenizer) trigger a lookup when
/// tapped (Requirements 7.1, 7.2). Falls back to plain text if the SDK cannot
/// tokenize.
class TappableText extends StatefulWidget {
  const TappableText({
    super.key,
    required this.sdk,
    required this.text,
    required this.language,
    required this.kind,
    required this.onLookup,
    this.style,
  });

  final LexiconSdk sdk;
  final String text;
  final LanguageCode language;
  final LookupContextKind kind;
  final ValueChanged<LookupContext> onLookup;
  final TextStyle? style;

  @override
  State<TappableText> createState() => _TappableTextState();
}

class _TappableTextState extends State<TappableText> {
  List<Token> _tokens = const [];
  final List<TapGestureRecognizer> _recognizers = [];

  @override
  void initState() {
    super.initState();
    _tokenize();
  }

  @override
  void didUpdateWidget(TappableText old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text || old.language != widget.language) {
      _tokenize();
    }
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  Future<void> _tokenize() async {
    final text = widget.text;
    final result = await widget.sdk.tokenize(text, widget.language);
    if (!mounted || text != widget.text) return;
    setState(() => _tokens = result.valueOrNull ?? const []);
  }

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();
    final text = widget.text;
    final style = widget.style ?? DefaultTextStyle.of(context).style;
    final spans = <InlineSpan>[];
    var pos = 0;
    for (final t in _tokens) {
      if (t.start < pos || t.end > text.length || t.start >= t.end) continue;
      if (t.start > pos) spans.add(TextSpan(text: text.substring(pos, t.start)));
      final recognizer = TapGestureRecognizer()
        ..onTap = () => widget.onLookup(LookupContext(
              token: t,
              surroundingText: text,
              sourceLanguage: widget.language,
              kind: widget.kind,
            ));
      _recognizers.add(recognizer);
      spans.add(TextSpan(
        text: text.substring(t.start, t.end),
        recognizer: recognizer,
        style: const TextStyle(decoration: TextDecoration.underline),
      ));
      pos = t.end;
    }
    if (pos < text.length) spans.add(TextSpan(text: text.substring(pos)));
    return Text.rich(TextSpan(style: style, children: spans));
  }
}
