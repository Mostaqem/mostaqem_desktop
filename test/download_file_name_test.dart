import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mostaqem/src/screens/home/data/surah.dart';
import 'package:mostaqem/src/screens/navigation/data/album.dart';
import 'package:mostaqem/src/screens/offline/repository/offline_repository.dart';
import 'package:mostaqem/src/screens/reciters/data/reciters_data.dart';
import 'package:mostaqem/src/screens/settings/providers/download_cache.dart';

import 'core/container.dart';

/// A temporary download folder, removed after the test.
Directory _tempDownloads() {
  final dir = Directory.systemTemp.createTempSync('downloads');
  addTearDown(() => dir.deleteSync(recursive: true));
  return dir;
}

ProviderContainer _containerFor(String path) => createContainer(
  overrides: [downloadDestinationProvider.overrideWithValue(AsyncData(path))],
);

void main() {
  group('downloadFileName', () {
    test('different recordings never share a file name', () {
      // The old sum-based name gave both of these 119.mp3.
      final a = downloadFileName(reciterID: 5, recitationID: 118, surahID: 1);
      final b = downloadFileName(reciterID: 5, recitationID: 117, surahID: 2);
      final otherReciter = downloadFileName(
        reciterID: 6,
        recitationID: 118,
        surahID: 1,
      );
      expect({a, b, otherReciter}, hasLength(3));
      expect(a, '5_118_1.mp3');
    });

    test('every name it makes is listed as a download', () {
      for (final surah in [1, 2, 114]) {
        final name = downloadFileName(
          reciterID: 123,
          recitationID: 45,
          surahID: surah,
        );
        expect(isDownloadFileName(name), isTrue, reason: name);
      }
    });
  });

  group('isDownloadFileName', () {
    test('accepts current and older downloads', () {
      expect(isDownloadFileName('5_118_1.mp3'), isTrue);
      expect(isDownloadFileName('119.mp3'), isTrue, reason: 'older downloads');
    });

    for (final name in [
      'men-t-2.mp3', // other apps' files
      '5_118.mp3', // two parts
      '5_118_1_9.mp3', // four parts
      '5__1.mp3', // empty part
      'abc.mp3',
      '.mp3',
      '5_118_1.m4a',
      '5_118_1.MP3', // the app always writes lower case
      '5_118_1.mp3.part', // unfinished download
      ' 5_118_1.mp3',
      '',
    ]) {
      test('rejects "$name"', () {
        expect(isDownloadFileName(name), isFalse);
      });
    }
  });

  group('downloadedFilesProvider', () {
    test('lists only app downloads at the top level', () async {
      final dir = _tempDownloads();
      File('${dir.path}/5_118_1.mp3').writeAsStringSync('');
      File('${dir.path}/119.mp3').writeAsStringSync('');
      File('${dir.path}/notes.txt').writeAsStringSync('');
      File('${dir.path}/song.mp3').writeAsStringSync('');
      Directory('${dir.path}/old').createSync();
      File('${dir.path}/old/5_118_2.mp3').writeAsStringSync('');

      final files = await _containerFor(dir.path)
          .read(downloadedFilesProvider.future);
      expect(files, {'5_118_1.mp3', '119.mp3'});
    });

    test('an empty folder has no downloads', () async {
      final dir = _tempDownloads();
      expect(
        await _containerFor(dir.path).read(downloadedFilesProvider.future),
        isEmpty,
      );
    });

    test('a folder that does not exist has no downloads', () async {
      final dir = _tempDownloads();
      expect(
        await _containerFor('${dir.path}/missing')
            .read(downloadedFilesProvider.future),
        isEmpty,
      );
    });
  });

  group('deleteAudio', () {
    test('deleting a file that is already gone succeeds', () async {
      final dir = _tempDownloads();
      await createContainer()
          .read(offlineRepo)
          .deleteAudio('${dir.path}/5_118_1.mp3');
    });

    test('deleting one download leaves the others', () async {
      final dir = _tempDownloads();
      final gone = File('${dir.path}/5_118_1.mp3')..writeAsStringSync('');
      final kept = File('${dir.path}/5_118_2.mp3')..writeAsStringSync('');
      final container = _containerFor(dir.path);

      await container.read(offlineRepo).deleteAudio(gone.path);
      container.invalidate(downloadedFilesProvider);

      expect(gone.existsSync(), isFalse);
      expect(kept.existsSync(), isTrue);
      expect(await container.read(downloadedFilesProvider.future), {
        '5_118_2.mp3',
      });
    });

    test('deleting a download refreshes both lists', () async {
      final dir = _tempDownloads();
      final file = File('${dir.path}/5_118_1.mp3')..writeAsStringSync('');
      final container = _containerFor(dir.path);
      final emitted = <AsyncValue<Object>>[];
      final subs = [
        container.listen(getLocalAudioProvider, (_, next) => emitted.add(next)),
        container.listen(
          downloadedFilesProvider,
          (_, next) => emitted.add(next),
        ),
      ];
      addTearDown(() {
        for (final sub in subs) {
          sub.close();
        }
      });
      await container.read(getLocalAudioProvider.future);
      expect(await container.read(downloadedFilesProvider.future), {
        '5_118_1.mp3',
      });
      emitted.clear();

      // Same steps as the Files screen's delete button.
      await container.read(offlineRepo).deleteAudio(file.path);
      container
        ..invalidate(getLocalAudioProvider)
        ..invalidate(downloadedFilesProvider);
      await pumpEventQueue();

      expect(file.existsSync(), isFalse);
      expect(await container.read(downloadedFilesProvider.future), isEmpty);
      // Both lists rebuilt (the screen used to throw CircularDependencyError).
      expect(emitted.where((e) => e.hasValue && !e.isLoading), hasLength(2));
    });
  });

  group('tilawaName', () {
    const surah = Surah(id: 1, name: 'الفاتحة', revelationPlace: 0);
    const reciter = Reciter(
      id: 5,
      name: 'الحصري',
      moshaf: [
        MoshafData(id: 117, name: 'ورش عن نافع', server: ''),
        MoshafData(id: 118, name: 'حفص عن عاصم - مرتل', server: ''),
      ],
    );
    const streamed = Album(
      surah: surah,
      reciter: reciter,
      url: '',
      recitationID: 118,
    );

    test("comes from the reciter's list by recitation id", () {
      expect(streamed.tilawaName, 'حفص عن عاصم - مرتل');
      expect(streamed.copyWith(recitationID: 117).tilawaName, 'ورش عن نافع');
    });

    test('a file tag wins over the list', () {
      expect(streamed.copyWith(tilawa: 'قالون').tilawaName, 'قالون');
    });

    test('an empty or blank tag falls back to the list', () {
      expect(streamed.copyWith(tilawa: '').tilawaName, 'حفص عن عاصم - مرتل');
      expect(streamed.copyWith(tilawa: '  ').tilawaName, 'حفص عن عاصم - مرتل');
    });

    test('is null when nothing matches', () {
      expect(streamed.copyWith(recitationID: 7).tilawaName, isNull);
      expect(
        streamed
            .copyWith(reciter: reciter.copyWith(moshaf: const []))
            .tilawaName,
        isNull,
      );
    });
  });
}
