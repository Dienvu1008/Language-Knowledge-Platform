import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lexicon_sdk/lexicon_sdk.dart';

import 'device_benchmark.dart';

/// Debug screen that runs [runDeviceBenchmark] on the open packs and shows
/// the report (release-readiness R8). The report is also written to the
/// device log, one line per row, prefixed `BENCH`, for
/// `adb logcat -s flutter`; record it in `docs/device-checklist.md`.
class BenchmarkScreen extends StatefulWidget {
  const BenchmarkScreen({super.key, required this.sdk});

  final LexiconSdk sdk;

  @override
  State<BenchmarkScreen> createState() => _BenchmarkScreenState();
}

class _BenchmarkScreenState extends State<BenchmarkScreen> {
  final _device = TextEditingController();
  String? _status;
  BenchmarkReport? _report;

  @override
  void dispose() {
    _device.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    setState(() {
      _report = null;
      _status = 'Starting';
    });
    final report = await runDeviceBenchmark(widget.sdk,
        device: _device.text.trim(),
        onProgress: (s) {
          if (mounted) setState(() => _status = s);
        });
    for (final line in report.markdown.split('\n')) {
      debugPrint('BENCH $line');
    }
    if (mounted) {
      setState(() {
        _report = report;
        _status = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = _report;
    final running = _status != null;
    return Scaffold(
      appBar: AppBar(title: const Text('Benchmark'), actions: [
        if (report != null)
          IconButton(
            key: const Key('copy-benchmark'),
            tooltip: 'Copy report',
            icon: const Icon(Icons.copy),
            onPressed: () =>
                Clipboard.setData(ClipboardData(text: report.markdown)),
          ),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(
          key: const Key('benchmark-device'),
          controller: _device,
          enabled: !running,
          decoration: const InputDecoration(
              labelText: 'Device (model, storage)',
              hintText: 'Galaxy Note10+ SM-N975F, UFS 3.0'),
        ),
        const SizedBox(height: 12),
        FilledButton(
          key: const Key('run-benchmark'),
          onPressed: running ? null : _run,
          child: const Text('Run'),
        ),
        if (running) ...[
          const SizedBox(height: 12),
          const LinearProgressIndicator(),
          Text(_status!, key: const Key('benchmark-status')),
        ],
        if (report != null) ...[
          const SizedBox(height: 12),
          SelectableText(report.markdown,
              key: const Key('benchmark-report'),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
        ],
      ]),
    );
  }
}
