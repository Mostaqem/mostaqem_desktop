import 'dart:async';
import 'dart:developer';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metadata_god/metadata_god.dart';
import 'package:mostaqem/src/screens/home/data/surah.dart';
import 'package:mostaqem/src/screens/navigation/data/album.dart';
import 'package:mostaqem/src/screens/reciters/data/reciters_data.dart';
import 'package:mostaqem/src/screens/settings/providers/download_cache.dart';
import 'package:path/path.dart' as p;

/// Name a download is saved under. Reciter, recitation and surah together
/// identify one recording, so the same one is never saved twice.
String downloadFileName({
  required int reciterID,
  required int recitationID,
  required int surahID,
}) => '${reciterID}_${recitationID}_$surahID.mp3';

/// Older downloads were named `<recitationID + surahID>.mp3`; still listed.
final _downloadName = RegExp(r'^\d+(_\d+_\d+)?\.mp3$');

bool isDownloadFileName(String name) => _downloadName.hasMatch(name);

class OfflineRepository {
  OfflineRepository(this.ref);
  final Ref ref;

  /// Top level only: the app saves downloads there, and walking a shared
  /// folder like Downloads recursively can take minutes.
  Stream<FileSystemEntity> getLocalAudio() async* {
    final downloadPath = await ref.watch(downloadDestinationProvider.future);
    yield* Directory(downloadPath!)
        .list(followLinks: false)
        .where(
          (file) => file is File && isDownloadFileName(p.basename(file.path)),
        );
  }

  /// Callers refresh the lists: invalidating [getLocalAudioProvider] from
  /// this ref throws, since that provider depends on this one.
  /// A file already removed outside the app counts as deleted.
  Future<void> deleteAudio(String path) async {
    try {
      await File(path).delete();
    } on PathNotFoundException {
      return;
    }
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
          tilawa: metadata.album,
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

/// File names of everything downloaded; the one check behind every
/// "is this surah downloaded?" question.
final FutureProvider<Set<String>> downloadedFilesProvider =
    FutureProvider.autoDispose<Set<String>>((ref) async {
      final downloadPath = await ref.watch(downloadDestinationProvider.future);
      final dir = Directory(downloadPath!);
      if (!dir.existsSync()) return {};
      return await dir
          .list(followLinks: false)
          .map((file) => p.basename(file.path))
          .where(isDownloadFileName)
          .toSet();
    });
