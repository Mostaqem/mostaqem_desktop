import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mostaqem/src/screens/home/data/surah.dart';
import 'package:mostaqem/src/screens/navigation/data/album.dart';
import 'package:mostaqem/src/screens/offline/repository/offline_repository.dart';
import 'package:mostaqem/src/screens/reciters/data/reciters_data.dart';
import 'package:mostaqem/src/screens/settings/providers/download_cache.dart';

import 'core/container.dart';

void main() {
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

  test('only the app downloads are listed', () {
    expect(isDownloadFileName('5_118_1.mp3'), isTrue);
    expect(isDownloadFileName('119.mp3'), isTrue, reason: 'older downloads');
    expect(isDownloadFileName('men-t-2.mp3'), isFalse);
    expect(isDownloadFileName('5_118.mp3'), isFalse);
    expect(isDownloadFileName('5_118_1.m4a'), isFalse);
  });

  test('deleting a file that is already gone succeeds', () async {
    final dir = Directory.systemTemp.createTempSync('downloads');
    addTearDown(() => dir.deleteSync(recursive: true));
    final container = createContainer();
    await container.read(offlineRepo).deleteAudio('${dir.path}/5_118_1.mp3');
  });

  test('deleting a download refreshes both lists', () async {
    final dir = Directory.systemTemp.createTempSync('downloads');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/5_118_1.mp3')..writeAsStringSync('');
    final container = createContainer(
      overrides: [
        downloadDestinationProvider.overrideWithValue(AsyncData(dir.path)),
      ],
    );
    final emitted = <AsyncValue<Object>>[];
    final subs = [
      container.listen(getLocalAudioProvider, (_, next) => emitted.add(next)),
      container.listen(downloadedFilesProvider, (_, next) => emitted.add(next)),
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

  test('tilawa name comes from the file tag, else the reciter', () {
    const surah = Surah(id: 1, name: 'الفاتحة', revelationPlace: 0);
    const reciter = Reciter(
      id: 5,
      name: 'الحصري',
      moshaf: [MoshafData(id: 118, name: 'حفص عن عاصم - مرتل', server: '')],
    );
    const streamed = Album(
      surah: surah,
      reciter: reciter,
      url: '',
      recitationID: 118,
    );
    expect(streamed.tilawaName, 'حفص عن عاصم - مرتل');
    expect(streamed.copyWith(recitationID: 7).tilawaName, isNull);
    expect(streamed.copyWith(tilawa: 'ورش عن نافع').tilawaName, 'ورش عن نافع');
  });
}
