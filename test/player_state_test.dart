import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit/media_kit.dart';
import 'package:mostaqem/src/screens/home/data/surah.dart';
import 'package:mostaqem/src/screens/navigation/data/album.dart';
import 'package:mostaqem/src/screens/navigation/data/player.dart';
import 'package:mostaqem/src/screens/navigation/repository/player_repository.dart';
import 'package:mostaqem/src/screens/reciters/data/reciters_data.dart';

Album _album(int surahID) => Album(
  surah: Surah(id: surahID, name: 'سورة $surahID', revelationPlace: 1),
  reciter: const Reciter(id: 1, name: 'قارئ', moshaf: []),
  url: 'https://example.com/$surahID.mp3',
  recitationID: 1,
);

void main() {
  group('formatDuration', () {
    for (final (duration, text) in [
      (Duration.zero, '00:00'),
      (const Duration(milliseconds: 999), '00:00'),
      (const Duration(seconds: 59), '00:59'),
      (const Duration(seconds: 60), '01:00'),
      (const Duration(seconds: 65), '01:05'),
      (const Duration(minutes: 59, seconds: 59), '59:59'),
      (const Duration(hours: 1), '1:00:00'),
      (const Duration(hours: 1, minutes: 30, seconds: 45), '1:30:45'),
      (const Duration(hours: 25), '25:00:00'),
    ]) {
      test('$duration → $text', () {
        expect(formatDuration(duration), text);
      });
    }
  });

  group('AudioState', () {
    test('starts stopped, empty and at full volume', () {
      final state = AudioState();
      expect(state.isPlaying, isFalse);
      expect(state.position, Duration.zero);
      expect(state.duration, Duration.zero);
      expect(state.volume, 1.0);
      expect(state.loop, PlaylistMode.none);
      expect(state.album, isNull);
      expect(state.queue, isEmpty);
      expect(state.queueIndex, isNull);
      expect(state.broadcastName, isNull);
    });

    test('copyWith with no arguments keeps every field', () {
      final state = AudioState(
        isPlaying: true,
        position: const Duration(seconds: 10),
        duration: const Duration(minutes: 3),
        volume: 0.4,
        loop: PlaylistMode.single,
        album: _album(1),
        nextAlbum: _album(2),
        isShuffle: true,
        queue: [_album(1), _album(2)],
        queueIndex: 1,
        broadcastName: 'إذاعة',
      );
      final copy = state.copyWith();
      expect(copy.isPlaying, state.isPlaying);
      expect(copy.position, state.position);
      expect(copy.duration, state.duration);
      expect(copy.volume, state.volume);
      expect(copy.loop, state.loop);
      expect(copy.album, state.album);
      expect(copy.nextAlbum, state.nextAlbum);
      expect(copy.isShuffle, state.isShuffle);
      expect(copy.queue, state.queue);
      expect(copy.queueIndex, state.queueIndex);
      expect(copy.broadcastName, state.broadcastName);
    });

    test('copyWith changes only the field it is given', () {
      final state = AudioState(album: _album(1), volume: 0.5);
      final paused = state.copyWith(isPlaying: false);
      final playing = state.copyWith(isPlaying: true);
      expect(playing.isPlaying, isTrue);
      expect(paused.isPlaying, isFalse);
      expect(playing.album?.surah.id, 1, reason: 'album kept');
      expect(playing.volume, 0.5, reason: 'volume kept');
    });

    test('volume 0 (muted) survives a copy', () {
      // `?? this.volume` must not treat 0 as missing.
      expect(AudioState(volume: 0).copyWith().volume, 0);
    });
  });
}
