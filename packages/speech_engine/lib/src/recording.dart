import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:lexicon_core/lexicon_core.dart';

/// Metadata of a retained recording.
final class RecordingInfo {
  const RecordingInfo({
    required this.id,
    required this.language,
    required this.createdAt,
  });

  final String id;
  final LanguageCode language;
  final DateTime createdAt;
}

/// Local-only storage for recordings the user chose to retain
/// (Requirement 11.2). Implementations must never send audio off the device.
abstract interface class RecordingStore {
  Future<Result<RecordingInfo, LkpError>> save(
      Uint8List audio, LanguageCode language, DateTime now);

  /// Retained recordings, newest first.
  Future<List<RecordingInfo>> list();

  Future<Result<Uint8List, LkpError>> read(String id);

  /// Deletes one recording.
  Future<Result<void, LkpError>> delete(String id);
}

/// In-memory [RecordingStore].
final class InMemoryRecordingStore implements RecordingStore {
  InMemoryRecordingStore({String Function()? idGenerator})
      : _nextId = idGenerator ?? _counterIds();

  final String Function() _nextId;
  final Map<String, (RecordingInfo, Uint8List)> _items = {};

  @override
  Future<Result<RecordingInfo, LkpError>> save(
      Uint8List audio, LanguageCode language, DateTime now) async {
    final info =
        RecordingInfo(id: _nextId(), language: language, createdAt: now);
    _items[info.id] = (info, Uint8List.fromList(audio));
    return Success(info);
  }

  @override
  Future<List<RecordingInfo>> list() async => _sorted(
      _items.values.map((e) => e.$1).toList());

  @override
  Future<Result<Uint8List, LkpError>> read(String id) async {
    final item = _items[id];
    if (item == null) return Failure(NotFoundError('Recording not found.'));
    return Success(Uint8List.fromList(item.$2));
  }

  @override
  Future<Result<void, LkpError>> delete(String id) async {
    if (_items.remove(id) == null) {
      return Failure(NotFoundError('Recording not found.'));
    }
    return const Success(null);
  }
}

/// File-backed [RecordingStore] under [directory]. Each recording is two
/// files, `<id>.audio` and `<id>.json` (language and creation time).
final class FileRecordingStore implements RecordingStore {
  FileRecordingStore(this.directory, {String Function()? idGenerator})
      : _nextId = idGenerator ?? _counterIds();

  final Directory directory;
  final String Function() _nextId;

  static final RegExp _safeId = RegExp(r'^[A-Za-z0-9_-]+$');

  File _audio(String id) =>
      File('${directory.path}${Platform.pathSeparator}$id.audio');
  File _meta(String id) =>
      File('${directory.path}${Platform.pathSeparator}$id.json');

  @override
  Future<Result<RecordingInfo, LkpError>> save(
      Uint8List audio, LanguageCode language, DateTime now) async {
    final id = _nextId();
    if (!_safeId.hasMatch(id)) {
      return Failure(ValidationError('Invalid recording id.', field: 'id'));
    }
    try {
      directory.createSync(recursive: true);
      await _audio(id).writeAsBytes(audio, flush: true);
      await _meta(id).writeAsString(jsonEncode({
        'language': language.tag,
        'createdAt': now.toUtc().millisecondsSinceEpoch,
      }));
    } on FileSystemException {
      return Failure(
          ProviderUnavailableError('Could not write the recording.'));
    }
    return Success(RecordingInfo(id: id, language: language, createdAt: now));
  }

  @override
  Future<List<RecordingInfo>> list() async {
    if (!directory.existsSync()) return const [];
    final out = <RecordingInfo>[];
    for (final f in directory.listSync().whereType<File>()) {
      if (!f.path.endsWith('.json')) continue;
      final name = f.uri.pathSegments.last;
      final id = name.substring(0, name.length - '.json'.length);
      if (!_safeId.hasMatch(id) || !_audio(id).existsSync()) continue;
      try {
        final m = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
        final lang = LanguageCode.parse(m['language'] as String).valueOrNull;
        if (lang == null) continue;
        out.add(RecordingInfo(
          id: id,
          language: lang,
          createdAt: DateTime.fromMillisecondsSinceEpoch(
              m['createdAt'] as int, isUtc: true),
        ));
      } catch (_) {
        continue;
      }
    }
    return _sorted(out);
  }

  @override
  Future<Result<Uint8List, LkpError>> read(String id) async {
    if (!_safeId.hasMatch(id) || !_audio(id).existsSync()) {
      return Failure(NotFoundError('Recording not found.'));
    }
    return Success(await _audio(id).readAsBytes());
  }

  @override
  Future<Result<void, LkpError>> delete(String id) async {
    if (!_safeId.hasMatch(id) || !_audio(id).existsSync()) {
      return Failure(NotFoundError('Recording not found.'));
    }
    _audio(id).deleteSync();
    if (_meta(id).existsSync()) _meta(id).deleteSync();
    return const Success(null);
  }
}

/// Applies the audio privacy policy (Requirements 11.1, 11.2): audio is
/// discarded after processing unless the user enabled retention, in which
/// case it is saved to the local [RecordingStore] only.
final class AudioPrivacyPolicy {
  AudioPrivacyPolicy({required this.store, this.retentionEnabled = false});

  final RecordingStore store;

  /// Off by default. When off, nothing is written anywhere.
  bool retentionEnabled;

  /// Call once audio processing completes. Returns the saved recording's
  /// info, or null when the audio was discarded (the default).
  Future<RecordingInfo?> onProcessingComplete(
      Uint8List audio, LanguageCode language, DateTime now) async {
    if (!retentionEnabled) return null;
    return (await store.save(audio, language, now)).valueOrNull;
  }

  /// Deletes one retained recording (Requirement 11.2).
  Future<Result<void, LkpError>> deleteRecording(String id) =>
      store.delete(id);
}

List<RecordingInfo> _sorted(List<RecordingInfo> items) => items
  ..sort((a, b) {
    final c = b.createdAt.compareTo(a.createdAt);
    return c != 0 ? c : a.id.compareTo(b.id);
  });

String Function() _counterIds() {
  var n = 0;
  final prefix = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  return () => 'rec-$prefix-${n++}';
}
