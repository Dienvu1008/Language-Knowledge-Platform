import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Reads a wordfreq "cBpack" file (vocabulary-selection D3): a gzipped
/// msgpack list whose first element is the header
/// `{'format': 'cB', 'version': 1}` and whose element `i + 1` lists the
/// words with frequency `-i` centibels. Returns word -> Zipf value
/// ((centibels + 900) / 100). Only the msgpack types the format uses are
/// decoded; anything else is a [FormatException].
Map<String, double> readCbpack(File file) =>
    decodeCbpack(gzip.decode(file.readAsBytesSync()));

/// [readCbpack] on already decompressed msgpack [bytes].
Map<String, double> decodeCbpack(List<int> bytes) {
  final value = _MsgPack(Uint8List.fromList(bytes)).read();
  if (value is! List || value.isEmpty) {
    throw const FormatException('cBpack: expected a non-empty list');
  }
  final header = value.first;
  if (header is! Map || header['format'] != 'cB' || header['version'] != 1) {
    throw FormatException('cBpack: unexpected header $header');
  }
  final out = <String, double>{};
  for (var i = 1; i < value.length; i++) {
    final bin = value[i];
    if (bin is! List) throw const FormatException('cBpack: bin is not a list');
    final zipf = (900 - (i - 1)) / 100;
    for (final w in bin) {
      if (w is! String) throw const FormatException('cBpack: word not a string');
      out.putIfAbsent(w, () => zipf);
    }
  }
  return out;
}

/// Encodes [bins] as a cBpack msgpack document (for tests and fixtures).
List<int> encodeCbpack(List<List<String>> bins) {
  final b = BytesBuilder();
  void len(int n, int fix, int fixMax, int c16, int c32) {
    if (n <= fixMax) {
      b.addByte(fix | n);
    } else if (n < 0x10000) {
      b
        ..addByte(c16)
        ..addByte(n >> 8)
        ..addByte(n & 0xff);
    } else {
      b
        ..addByte(c32)
        ..add([n >> 24, (n >> 16) & 0xff, (n >> 8) & 0xff, n & 0xff]);
    }
  }

  void str(String s) {
    final u = utf8.encode(s);
    if (u.length <= 31) {
      b.addByte(0xa0 | u.length);
    } else if (u.length < 0x100) {
      b
        ..addByte(0xd9)
        ..addByte(u.length);
    } else {
      len(u.length, 0, -1, 0xda, 0xdb);
    }
    b.add(u);
  }

  len(bins.length + 1, 0x90, 15, 0xdc, 0xdd);
  b.addByte(0x82);
  str('format');
  str('cB');
  str('version');
  b.addByte(1);
  for (final bin in bins) {
    len(bin.length, 0x90, 15, 0xdc, 0xdd);
    bin.forEach(str);
  }
  return b.takeBytes();
}

final class _MsgPack {
  _MsgPack(this._b);
  final Uint8List _b;
  int _i = 0;

  int _u8() {
    if (_i >= _b.length) throw const FormatException('msgpack: truncated');
    return _b[_i++];
  }

  int _un(int n) {
    var v = 0;
    for (var k = 0; k < n; k++) {
      v = (v << 8) | _u8();
    }
    return v;
  }

  int _sn(int n) {
    final v = _un(n);
    final bits = n * 8;
    return v >= (1 << (bits - 1)) ? v - (1 << bits) : v;
  }

  String _str(int n) {
    if (_i + n > _b.length) throw const FormatException('msgpack: truncated');
    final s = utf8.decode(Uint8List.sublistView(_b, _i, _i + n));
    _i += n;
    return s;
  }

  List<Object?> _list(int n) => [for (var k = 0; k < n; k++) read()];

  Map<Object?, Object?> _map(int n) => {
        for (var k = 0; k < n; k++) read(): read(),
      };

  Object? read() {
    final c = _u8();
    if (c <= 0x7f) return c;
    if (c >= 0xe0) return c - 0x100;
    if (c >= 0xa0 && c <= 0xbf) return _str(c & 0x1f);
    if (c >= 0x90 && c <= 0x9f) return _list(c & 0x0f);
    if (c >= 0x80 && c <= 0x8f) return _map(c & 0x0f);
    return switch (c) {
      0xc0 => null,
      0xc2 => false,
      0xc3 => true,
      0xcc => _un(1),
      0xcd => _un(2),
      0xce => _un(4),
      0xd0 => _sn(1),
      0xd1 => _sn(2),
      0xd2 => _sn(4),
      0xd9 => _str(_un(1)),
      0xda => _str(_un(2)),
      0xdb => _str(_un(4)),
      0xdc => _list(_un(2)),
      0xdd => _list(_un(4)),
      0xde => _map(_un(2)),
      0xdf => _map(_un(4)),
      _ => throw FormatException(
          'msgpack: unsupported type 0x${c.toRadixString(16)}'),
    };
  }
}
