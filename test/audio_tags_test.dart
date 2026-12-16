import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mostaqem/src/shared/audio_tags/audio_tags.dart';

const _title = 'الدّخان';
const _artist = 'أحمد بن علي العجمي';
const _album = 'حفص عن عاصم - مرتل';

/// A few silent MPEG frames: enough to tell audio bytes from tag bytes.
Uint8List _audio() {
  final frame = Uint8List(417)..setAll(0, [0xFF, 0xFB, 0x90, 0x64]);
  for (var i = 4; i < frame.length; i++) {
    frame[i] = i % 251;
  }
  return Uint8List.fromList([for (var i = 0; i < 4; i++) ...frame]);
}

Uint8List _synchsafe(int v) => Uint8List.fromList([
  (v >> 21) & 0x7F,
  (v >> 14) & 0x7F,
  (v >> 7) & 0x7F,
  v & 0x7F,
]);

Uint8List _uint32(int v) => Uint8List(4)..buffer.asByteData().setUint32(0, v);

Uint8List _utf16Bom(String s) => Uint8List.fromList([
  1,
  0xFF,
  0xFE,
  for (final u in s.codeUnits) ...[u & 0xFF, u >> 8],
]);

/// An ID3v2.3 frame: plain 32-bit size.
List<int> _v3Frame(String id, List<int> content) => [
  ...ascii.encode(id),
  ..._uint32(content.length),
  0,
  0,
  ...content,
];

List<int> _tag(int major, List<int> frames, {int flags = 0}) => [
  ...ascii.encode('ID3'),
  major,
  0,
  flags,
  ..._synchsafe(frames.length),
  ...frames,
];

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('audio_tags_test'));
  tearDown(() => dir.deleteSync(recursive: true));

  File fileWith(List<int> bytes) =>
      File('${dir.path}/surah.mp3')..writeAsBytesSync(bytes);

  test('reads a download tagged by metadata_god', () async {
    final tags = await readAudioTags('test/fixtures/metadata_god_tagged.mp3');
    expect(tags.title, _title);
    expect(tags.artist, _artist);
    expect(tags.album, _album);
    expect(tags.genre, 'Quran');
    expect(tags.discNumber, 44);
  });

  test('a file without a tag reads as empty', () async {
    final tags = await readAudioTags(fileWith(_audio()).path);
    expect(tags.title, isNull);
    expect(tags.discNumber, isNull);
  });

  test('writes then reads Arabic tags and keeps the audio', () async {
    final audio = _audio();
    final file = fileWith(audio);

    await writeAudioTags(
      file.path,
      const AudioTags(
        title: _title,
        artist: _artist,
        album: _album,
        genre: 'Quran',
        discNumber: 44,
      ),
    );

    final tags = await readAudioTags(file.path);
    expect(tags.title, _title);
    expect(tags.artist, _artist);
    expect(tags.album, _album);
    expect(tags.genre, 'Quran');
    expect(tags.discNumber, 44);

    final bytes = file.readAsBytesSync();
    expect(bytes[3], 4, reason: 'an untagged file gets ID3v2.4');
    expect(bytes.sublist(bytes.length - audio.length), audio);
    expect(File('${file.path}.tagging').existsSync(), isFalse);
  });

  test(
    'rewriting replaces the old tag instead of stacking a new one',
    () async {
      final audio = _audio();
      final file = fileWith(audio);
      await writeAudioTags(
        file.path,
        const AudioTags(title: 'old', album: 'x'),
      );
      await writeAudioTags(file.path, const AudioTags(title: _title));

      final tags = await readAudioTags(file.path);
      expect(tags.title, _title);
      expect(tags.album, isNull, reason: 'null fields are removed');

      final bytes = file.readAsBytesSync();
      expect(bytes.sublist(bytes.length - audio.length), audio);
      expect(
        ascii.decode(bytes, allowInvalid: true).indexOf('ID3', 3),
        -1,
        reason: 'only one tag',
      );
    },
  );

  test('reads ID3v2.3 UTF-16 frames and a "n/total" disc number', () async {
    final file = fileWith([
      ..._tag(3, [
        ..._v3Frame('TIT2', _utf16Bom(_title)),
        ..._v3Frame('TPE1', _utf16Bom(_artist)),
        ..._v3Frame('TPOS', [0, ...ascii.encode('7/114')]),
      ]),
      ..._audio(),
    ]);

    final tags = await readAudioTags(file.path);
    expect(tags.title, _title);
    expect(tags.artist, _artist);
    expect(tags.discNumber, 7);
  });

  test('keeps ID3v2.3 and its other frames when writing', () async {
    final comment = _v3Frame('COMM', [0, ...ascii.encode('engkeep me')]);
    final audio = _audio();
    final file = fileWith([
      ..._tag(3, [..._v3Frame('TIT2', _utf16Bom('old')), ...comment]),
      ..._audio(),
    ]);

    await writeAudioTags(file.path, const AudioTags(title: _title));

    final bytes = file.readAsBytesSync();
    expect(bytes[3], 3);
    expect((await readAudioTags(file.path)).title, _title);
    final latin = latin1.decode(bytes);
    expect(latin.contains('keep me'), isTrue);
    expect(bytes.sublist(bytes.length - audio.length), audio);
  });

  test('undoes ID3v2.3 tag-wide unsynchronisation', () async {
    // "ÿ" in Latin-1 is FF, which unsynchronisation stores as FF 00.
    final frames = _v3Frame('TIT2', [0, 0x41, 0xFF, 0x42]);
    final unsynced = <int>[];
    for (final b in frames) {
      unsynced.add(b);
      if (b == 0xFF) unsynced.add(0);
    }
    final file = fileWith([..._tag(3, unsynced, flags: 0x80), ..._audio()]);

    expect((await readAudioTags(file.path)).title, 'AÿB');
  });

  test('reads ID3v2.2 three-letter frames', () async {
    List<int> frame(String id, String text) {
      final content = [0, ...latin1.encode(text)];
      return [...ascii.encode(id), 0, 0, content.length, ...content];
    }

    final file = fileWith([
      ..._tag(2, [...frame('TT2', 'Al-Fatiha'), ...frame('TPA', '1')]),
      ..._audio(),
    ]);

    final tags = await readAudioTags(file.path);
    expect(tags.title, 'Al-Fatiha');
    expect(tags.discNumber, 1);
  });
}
