import 'dart:async';
import 'dart:developer';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metadata_god/metadata_god.dart';
import 'package:mostaqem/src/screens/home/data/surah.dart';
import 'package:mostaqem/src/screens/navigation/data/album.dart';
import 'package:mostaqem/src/screens/navigation/widgets/providers/playing_provider.dart';
import 'package:mostaqem/src/screens/reciters/data/reciters_data.dart';
import 'package:mostaqem/src/screens/settings/providers/download_cache.dart';
import 'package:path/path.dart' as p;

class OfflineRepository {
  OfflineRepository(this.ref);
  final Ref ref;

  /// Top level only: the app saves downloads there as `<id>.mp3`, and walking
  /// a shared folder like Downloads recursively can take minutes.
  Stream<FileSystemEntity> getLocalAudio() async* {
    final downloadPath = await ref.watch(downloadDestinationProvider.future);
    final dir = Directory(downloadPath!);
    yield* dir
        .list(followLinks: false)
        .where(
          (file) =>
              file is File &&
              p.extension(file.path) == '.mp3' &&
              int.tryParse(p.basenameWithoutExtension(file.path)) != null,
        );
  }

  Future<List<int>> getDownloadsFiles() async {
    final filenames = <int>[];
    final downloadPath = await ref.watch(downloadDestinationProvider.future);

    final directory = Directory(downloadPath!);

    // ✅ Check if directory exists
    if (!directory.existsSync()) {
      // Option A: return empty list

      // Option B: reset to default folder
      return [];
    }

    try {
      final files = directory.listSync();
      for (final file in files) {
        final id = int.tryParse(p.basenameWithoutExtension(file.path));
        if (id != null) filenames.add(id);
      }
    } on Object catch (e) {
      // fallback if something unexpected goes wrong
      debugPrint('Error reading downloads folder: $e');
    }

    return filenames;
  }

  Stream<List<Album>> loadAudioAsAlbum() async* {
    final albums = <Album>[];
    final localAudios = getLocalAudio();

    await for (final audio in localAudios) {
      final Metadata metadata;
      try {
        metadata = await MetadataGod.readMetadata(file: audio.path);
      } on Object catch (e) {
        log('[Error reading metadata] ${audio.path}', error: e);
        continue;
      }
      if (metadata.title != null) {
        final album = Album(
          recitationID: 0,
          surah: Surah(
            id: metadata.discNumber ?? 0,
            name: metadata.title ?? '',
            revelationPlace: 0,
          ),
          reciter: Reciter(id: 1, moshaf: [], name: metadata.artist ?? ''),
          url: audio.path,
          isLocal: true,
        );

        albums.add(album);
      }
    }

    yield albums;
  }
}

final Provider<OfflineRepository> offlineRepo = Provider(OfflineRepository.new);

final StreamProvider<List<Album>> getLocalAudioProvider =
    StreamProvider.autoDispose<List<Album>>((ref) async* {
      final repo = ref.watch(offlineRepo);
      yield* repo.loadAudioAsAlbum();
    });

final FutureProvider<bool> isAudioDownloaded = FutureProvider.autoDispose<bool>(
  (ref) async {
    final repo = ref.watch(offlineRepo);

    final localAudios = await repo.getDownloadsFiles();
    final player = ref.watch(currentAlbumProvider);
    final recitationID = player?.recitationID ?? 0;
    final surahID = player?.surah.id ?? 0;
    final downloadedSurah = recitationID + surahID;
    if (localAudios.contains(downloadedSurah)) {
      return true;
    }
    return false;
  },
);
