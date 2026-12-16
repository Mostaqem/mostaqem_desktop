import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// The ID3v2 tags Mostaqem keeps on downloaded `.mp3` files.
///
/// Reads ID3v2.2, 2.3 and 2.4 tags in any of their text encodings, and writes
/// back in the version the file already has (2.4 for an untagged file), so
/// downloads tagged by older versions of the app keep working.
class AudioTags {
  const new({this.title, this.artist, this.album, this.genre, this.discNumber});

  /// Surah name (`TIT2`).
  final String? title;

  /// Reciter name (`TPE1`).
  final String? artist;

  /// Tilawa name (`TALB`).
  final String? album;

  /// Always `Quran` for downloads (`TCON`).
  final String? genre;

  /// Surah number (`TPOS`).
  final int? discNumber;

  @override
  String toString() =>
      'AudioTags(title: $title, artist: $artist, album: $album, '
      'genre: $genre, discNumber: $discNumber)';
}

/// The tags at the start of the file at [path], or empty tags when it has
/// no ID3v2 tag. Throws a [FileSystemException] when it cannot be read.
Future<AudioTags> readAudioTags(String path) async {
  final file = await File(path).open();
  try {
    final tag = await _readTag(file);
    if (tag == null) return const AudioTags();
    final text = <String, String>{};
    for (final frame in tag.frames) {
      final id = _v22Ids[frame.id] ?? frame.id;
      if (!_textFrames.contains(id) || text.containsKey(id)) continue;
      final value = _decodeText(frame.readableData);
      if (value != null && value.isNotEmpty) text[id] = value;
    }
    return AudioTags(
      title: text['TIT2'],
      artist: text['TPE1'],
      album: text['TALB'],
      genre: text['TCON'],
      discNumber: _parseNumber(text['TPOS']),
    );
  } finally {
    await file.close();
  }
}

/// Replaces the tags of the `.mp3` at [path] with [tags]; null fields are
/// removed. Frames this app does not manage (artwork, comments...) are kept.
///
/// The new file is written beside the old one and then moved over it, so a
/// failure never leaves a half-written file.
Future<void> writeAudioTags(String path, AudioTags tags) async {
  final source = File(path);
  final temp = File('$path.tagging');

  final reader = await source.open();
  final _Tag? existing;
  try {
    existing = await _readTag(reader);
  } finally {
    await reader.close();
  }

  // ID3v2.2 frames cannot be copied into a newer tag, so 2.2 is replaced.
  final version = existing?.major == 3 ? 3 : 4;
  final body = BytesBuilder(copy: false);
  void addText(String id, String? value) {
    if (value == null || value.isEmpty) return;
    body.add(_frame(version, id, _encodeText(version, value)));
  }

  addText('TIT2', tags.title);
  addText('TPE1', tags.artist);
  addText('TALB', tags.album);
  addText('TCON', tags.genre);
  addText('TPOS', tags.discNumber?.toString());
  if (existing != null && existing.major == version) {
    for (final frame in existing.frames) {
      if (_textFrames.contains(frame.id)) continue;
      body.add(frame.raw);
    }
  }

  final frames = body.takeBytes();
  final header = Uint8List(10)
    ..setAll(0, ascii.encode('ID3'))
    ..[3] = version
    ..[4] = 0
    ..[5] = 0; // No unsynchronisation, extended header or footer.
  _putSynchsafe(header, 6, frames.length);

  final sink = temp.openWrite();
  try {
    sink
      ..add(header)
      ..add(frames);
    await sink.addStream(source.openRead(existing?.end ?? 0));
    await sink.close();
    await temp.rename(path);
  } on Object {
    await sink.close().catchError((_) {});
    if (temp.existsSync()) await temp.delete();
    rethrow;
  }
}

/// The text frames this app reads and writes.
const _textFrames = {'TIT2', 'TPE1', 'TALB', 'TCON', 'TPOS'};

/// ID3v2.2's three-letter names for [_textFrames].
const _v22Ids = {
  'TT2': 'TIT2',
  'TP1': 'TPE1',
  'TAL': 'TALB',
  'TCO': 'TCON',
  'TPA': 'TPOS',
};

class _Frame {
  new(this.id, this.raw, this.readableData);

  final String id;

  /// The whole frame, header included, as stored in the tag.
  final Uint8List raw;

  /// The frame content, with any per-frame unsynchronisation undone.
  /// Null when the frame is compressed or encrypted.
  final Uint8List? readableData;
}

class _Tag {
  new(this.major, this.end, this.frames);

  final int major;

  /// Offset of the first byte after the tag: where the audio starts.
  final int end;
  final List<_Frame> frames;
}

Future<_Tag?> _readTag(RandomAccessFile file) async {
  await file.setPosition(0);
  final header = await file.read(10);
  if (header.length < 10 ||
      header[0] != 0x49 || // I
      header[1] != 0x44 || // D
      header[2] != 0x33) {
    // 3
    return null;
  }
  final major = header[3];
  if (major < 2 || major > 4) return null;
  final flags = header[5];
  final size = _synchsafe(header, 6);
  final hasFooter = major == 4 && flags & 0x10 != 0;
  final end = 10 + size + (hasFooter ? 10 : 0);

  var data = await file.read(size);
  if (data.length < size) return _Tag(major, end, const []);

  // Before 2.4, unsynchronisation applies to the whole tag at once.
  final unsynchronised = flags & 0x80 != 0;
  if (unsynchronised && major < 4) data = _resync(data);

  var offset = 0;
  if (flags & 0x40 != 0 && major >= 3) {
    // Extended header: 2.3 gives its size without these four bytes, 2.4
    // as a synchsafe size that includes them.
    if (data.length < 4) return _Tag(major, end, const []);
    offset = major == 3 ? _uint32(data, 0) + 4 : _synchsafe(data, 0);
  }

  final frames = <_Frame>[];
  final idLength = major == 2 ? 3 : 4;
  final headerLength = major == 2 ? 6 : 10;
  while (offset + headerLength <= data.length) {
    if (data[offset] == 0) break; // Padding.
    final id = ascii.decode(
      data.sublist(offset, offset + idLength),
      allowInvalid: true,
    );
    if (!RegExp(r'^[A-Z0-9]+$').hasMatch(id)) break;

    final int frameSize;
    var formatFlags = 0;
    if (major == 2) {
      frameSize =
          data[offset + 3] << 16 | data[offset + 4] << 8 | data[offset + 5];
    } else {
      frameSize = major == 4
          ? _synchsafe(data, offset + 4)
          : _uint32(data, offset + 4);
      formatFlags = data[offset + 9];
    }
    final start = offset + headerLength;
    final stop = start + frameSize;
    if (frameSize <= 0 || stop > data.length) break;

    frames.add(
      _Frame(
        id,
        Uint8List.sublistView(data, offset, stop),
        _frameContent(major, formatFlags, data, start, stop),
      ),
    );
    offset = stop;
  }
  return _Tag(major, end, frames);
}

Uint8List? _frameContent(
  int major,
  int formatFlags,
  Uint8List data,
  int start,
  int stop,
) {
  var content = Uint8List.sublistView(data, start, stop);
  if (major == 3) {
    // Compressed or encrypted.
    if (formatFlags & 0xC0 != 0) return null;
    // Grouping identity byte.
    if (formatFlags & 0x20 != 0) content = Uint8List.sublistView(content, 1);
  } else if (major == 4) {
    if (formatFlags & 0x0C != 0) return null; // Compressed or encrypted.
    var skip = 0;
    if (formatFlags & 0x40 != 0) skip += 1; // Grouping identity.
    if (formatFlags & 0x01 != 0) skip += 4; // Data length indicator.
    if (skip > content.length) return null;
    content = Uint8List.sublistView(content, skip);
    if (formatFlags & 0x02 != 0) content = _resync(content);
  }
  return content;
}

String? _decodeText(Uint8List? data) {
  if (data == null || data.isEmpty) return null;
  final bytes = Uint8List.sublistView(data, 1);
  final String text;
  switch (data[0]) {
    case 0:
      text = latin1.decode(bytes);
    case 1:
      text = _decodeUtf16(bytes, bigEndian: false, readBom: true);
    case 2:
      text = _decodeUtf16(bytes, bigEndian: true, readBom: false);
    case 3:
      text = utf8.decode(bytes, allowMalformed: true);
    default:
      return null;
  }
  // 2.4 separates several values with nulls; the first is enough here.
  final firstValue = text.split('\u0000').first;
  return firstValue.trim();
}

String _decodeUtf16(
  Uint8List bytes, {
  required bool bigEndian,
  required bool readBom,
}) {
  var start = 0;
  var big = bigEndian;
  if (readBom && bytes.length >= 2) {
    if (bytes[0] == 0xFF && bytes[1] == 0xFE) {
      big = false;
      start = 2;
    } else if (bytes[0] == 0xFE && bytes[1] == 0xFF) {
      big = true;
      start = 2;
    }
  }
  final units = <int>[];
  for (var i = start; i + 1 < bytes.length; i += 2) {
    final unit = big
        ? bytes[i] << 8 | bytes[i + 1]
        : bytes[i + 1] << 8 | bytes[i];
    if (unit == 0) break;
    units.add(unit);
  }
  return String.fromCharCodes(units);
}

/// Text frame content: UTF-8 in 2.4; 2.3 has no UTF-8, so UTF-16 with a BOM.
Uint8List _encodeText(int version, String value) {
  if (version == 4) return Uint8List.fromList([3, ...utf8.encode(value)]);
  final bytes = BytesBuilder(copy: false)..add([1, 0xFF, 0xFE]);
  for (final unit in value.codeUnits) {
    bytes.add([unit & 0xFF, unit >> 8]);
  }
  return bytes.takeBytes();
}

Uint8List _frame(int version, String id, Uint8List content) {
  final header = Uint8List(10)..setAll(0, ascii.encode(id));
  if (version == 4) {
    _putSynchsafe(header, 4, content.length);
  } else {
    ByteData.sublistView(header).setUint32(4, content.length);
  }
  return (BytesBuilder(copy: false)
        ..add(header)
        ..add(content))
      .takeBytes();
}

/// `"5"` or `"5/114"` as 5.
int? _parseNumber(String? value) =>
    value == null ? null : int.tryParse(value.split('/').first.trim());

/// Undoes unsynchronisation: every `FF 00` becomes `FF`.
Uint8List _resync(Uint8List data) {
  final out = BytesBuilder(copy: false);
  var i = 0;
  while (i < data.length) {
    out.addByte(data[i]);
    if (data[i] == 0xFF && i + 1 < data.length && data[i + 1] == 0) i++;
    i++;
  }
  return out.takeBytes();
}

int _synchsafe(List<int> b, int o) =>
    (b[o] & 0x7F) << 21 |
    (b[o + 1] & 0x7F) << 14 |
    (b[o + 2] & 0x7F) << 7 |
    (b[o + 3] & 0x7F);

int _uint32(List<int> b, int o) =>
    b[o] << 24 | b[o + 1] << 16 | b[o + 2] << 8 | b[o + 3];

void _putSynchsafe(Uint8List b, int o, int value) {
  b
    ..[o] = (value >> 21) & 0x7F
    ..[o + 1] = (value >> 14) & 0x7F
    ..[o + 2] = (value >> 7) & 0x7F
    ..[o + 3] = value & 0x7F;
}
