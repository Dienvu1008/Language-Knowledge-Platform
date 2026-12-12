import 'package:flutter/material.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';

/// Form for the private user dictionary (user-dictionary task 8):
/// - a new User_Entry with a first meaning and translation;
/// - a meaning added to an existing entry ([lexeme] given);
/// - a meaning edited ([sense] given).
///
/// Pops with `true` after a successful save. Validation errors from the SDK
/// are shown under the form.
class UserEntryScreen extends StatefulWidget {
  const UserEntryScreen({
    super.key,
    required this.sdk,
    this.lexeme,
    this.sense,
    this.initialLemma = '',
  });

  final LexiconSdk sdk;

  /// The entry to add a meaning to, or null for a new entry.
  final Lexeme? lexeme;

  /// The User_Sense to edit, or null.
  final WordSense? sense;

  final String initialLemma;

  @override
  State<UserEntryScreen> createState() => _UserEntryScreenState();
}

class _UserEntryScreenState extends State<UserEntryScreen> {
  late final _lemma = TextEditingController(text: widget.initialLemma);
  final _language = TextEditingController(text: 'en');
  final _pos = TextEditingController(text: 'noun');
  late final _definition =
      TextEditingController(text: widget.sense?.definitionText ?? '');
  final _translation = TextEditingController();
  final _translationLanguage = TextEditingController(text: 'vi');
  String? _error;
  bool _saving = false;

  bool get _newEntry => widget.lexeme == null && widget.sense == null;

  @override
  void dispose() {
    for (final c in [
      _lemma,
      _language,
      _pos,
      _definition,
      _translation,
      _translationLanguage,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final d = widget.sdk.userDictionary;
    final error = await () async {
      final sense = widget.sense;
      if (sense != null) {
        return (await d.updateSense(sense.id, definition: _definition.text))
            .errorOrNull;
      }
      var lexeme = widget.lexeme;
      if (lexeme == null) {
        final created = await d.createEntry(
            lemma: _lemma.text,
            languageCode: _language.text,
            partOfSpeech: _pos.text);
        if (created.errorOrNull case final e?) return e;
        lexeme = created.valueOrNull!;
      }
      if (_definition.text.trim().isEmpty && !_newEntry) {
        return const ValidationError('definition must not be empty.',
            field: 'definition');
      }
      if (_definition.text.trim().isEmpty) return null;
      final added = await d.addSense(lexeme.id,
          definition: _definition.text,
          definitionLanguageCode: lexeme.languageCode.tag);
      if (added.errorOrNull case final e?) return e;
      if (_translation.text.trim().isEmpty) return null;
      return (await d.addTranslation(added.valueOrNull!.id,
              text: _translation.text,
              targetLanguageCode: _translationLanguage.text))
          .errorOrNull;
    }();
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _saving = false;
        _error = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.sense != null;
    return Scaffold(
      appBar: AppBar(
          title: Text(editing
              ? 'Edit my meaning'
              : _newEntry
                  ? 'Add word'
                  : 'Add my meaning to "${widget.lexeme!.lemma}"')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_newEntry) ...[
            TextField(
                key: const Key('user-lemma'),
                controller: _lemma,
                decoration: const InputDecoration(labelText: 'Word')),
            TextField(
                key: const Key('user-language'),
                controller: _language,
                decoration: const InputDecoration(labelText: 'Language (BCP 47)')),
            TextField(
                key: const Key('user-pos'),
                controller: _pos,
                decoration: const InputDecoration(labelText: 'Part of speech')),
          ],
          TextField(
              key: const Key('user-definition'),
              controller: _definition,
              maxLines: null,
              decoration: const InputDecoration(labelText: 'My meaning')),
          if (!editing) ...[
            TextField(
                key: const Key('user-translation'),
                controller: _translation,
                decoration: const InputDecoration(labelText: 'Translation')),
            TextField(
                key: const Key('user-translation-language'),
                controller: _translationLanguage,
                decoration:
                    const InputDecoration(labelText: 'Translation language')),
          ],
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!,
                  key: const Key('user-error'),
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('user-save'),
            onPressed: _saving ? null : _save,
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
