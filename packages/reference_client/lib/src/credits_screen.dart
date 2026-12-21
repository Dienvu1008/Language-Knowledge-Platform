import 'package:flutter/material.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';

/// Credits of the open packs (release-readiness R3, Requirement 1.5): every
/// source with its license, credit and home page, built only from
/// `LexiconSdk.dataSources`. Licenses that must ship in full open on
/// Flutter's license page.
class CreditsScreen extends StatefulWidget {
  const CreditsScreen({super.key, required this.sdk});

  final LexiconSdk sdk;

  @override
  State<CreditsScreen> createState() => _CreditsScreenState();
}

class _CreditsScreenState extends State<CreditsScreen> {
  List<DataSource>? _sources;

  static const _kinds = {
    'content': 'Dictionary and sentences',
    'selection': 'Word selection and frequencies',
    'audio': 'Pronunciation recordings',
    'media': 'Pictures',
    'annotations': 'Emoji names',
  };

  @override
  void initState() {
    super.initState();
    widget.sdk.dataSources().then((r) {
      if (mounted) setState(() => _sources = r.valueOrNull ?? const []);
    });
  }

  @override
  Widget build(BuildContext context) {
    final sources = _sources;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Credits')),
      body: sources == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (sources.isEmpty)
                  const Text('No packs are open.', key: Key('credits-empty')),
                for (final kind in {for (final s in sources) s.kind}) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 16, bottom: 4),
                    child: Text(_kinds[kind] ?? kind,
                        style: textTheme.titleMedium),
                  ),
                  for (final s in sources)
                    if (s.kind == kind) _source(s, textTheme),
                ],
                const Divider(),
                TextButton(
                  key: const Key('open-license-texts'),
                  onPressed: () => showLicensePage(context: context),
                  child: const Text('License texts'),
                ),
              ],
            ),
    );
  }

  Widget _source(DataSource s, TextTheme textTheme) => Padding(
        key: Key('credit-${s.key}'),
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.version.isEmpty ? s.name : '${s.name} (${s.version})',
                style: textTheme.bodyLarge),
            Text(s.attribution, style: textTheme.bodySmall),
            Text(
                [
                  'License: ${s.licenseId}',
                  if (s.licenseUrl.isNotEmpty) s.licenseUrl,
                  if (s.sourceUrl.isNotEmpty) 'Source: ${s.sourceUrl}',
                  'Packs: ${s.packIds.join(', ')}',
                ].join(' · '),
                style: textTheme.bodySmall),
          ],
        ),
      );
}
