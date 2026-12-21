/// reference_client package entry point.
library;

export 'src/app.dart' show ReferenceApp;
export 'src/benchmark_screen.dart' show BenchmarkScreen;
export 'src/bootstrap.dart' show buildReferenceSdk;
export 'src/credits_screen.dart' show CreditsScreen;
export 'src/device_benchmark.dart'
    show
        BenchmarkLanguage,
        BenchmarkReport,
        BenchmarkRow,
        deviceBenchmarkLanguages,
        runDeviceBenchmark;
export 'src/history_screen.dart' show HistoryScreen;
export 'src/lexeme_detail_screen.dart' show LexemeDetailScreen;
export 'src/lookup_sheet.dart' show LookupSheet;
export 'src/native_tts_provider.dart'
    show FlutterNativeTtsProvider, NoDeviceVoiceProvider, deviceVoiceProvider;
export 'src/search_screen.dart' show SearchScreen;
export 'src/tappable_text.dart' show TappableText;
export 'src/user_entry_screen.dart' show UserEntryScreen;
