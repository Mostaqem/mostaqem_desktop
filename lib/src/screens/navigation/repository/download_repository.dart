import 'dart:developer';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:metadata_god/metadata_god.dart';
import 'package:mostaqem/src/core/posthog/posthog.dart';
import 'package:mostaqem/src/screens/home/providers/home_providers.dart';
import 'package:mostaqem/src/screens/navigation/data/album.dart';
import 'package:mostaqem/src/screens/navigation/widgets/player/download_manager.dart';
import 'package:mostaqem/src/screens/navigation/widgets/providers/playing_provider.dart';
import 'package:mostaqem/src/screens/offline/repository/offline_repository.dart';
import 'package:mostaqem/src/screens/reciters/providers/reciters_repository.dart';
import 'package:mostaqem/src/screens/settings/providers/download_cache.dart';
import 'package:path/path.dart' as p;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'download_repository.g.dart';

final StateProvider<CancelToken> cancelTokenProvider =
    StateProvider.autoDispose<CancelToken>((ref) => CancelToken());

enum DownloadState { pending, downloading, finished, cancelled }

class DownloadProgress {
  DownloadProgress({
    required this.count,
    required this.total,
    this.downloadState = DownloadState.pending,
    this.album,
  });
  final int count;
  final int total;
  DownloadState downloadState;

  /// What is being downloaded, with its tilawa name filled in.
  final Album? album;

  DownloadProgress copyWith({
    int? count,
    int? total,
    DownloadState? downloadState,
  }) => DownloadProgress(
    count: count ?? this.count,
    total: total ?? this.total,
    downloadState: downloadState ?? this.downloadState,
    album: album,
  );
}

@riverpod
class DownloadAudio extends _$DownloadAudio {
  @override
  DownloadProgress? build() {
    return null;
  }

  Future<void> downloadSurah({required int surahID}) async {
    final downloadPath = ref.read(downloadDestinationProvider).requireValue;
    final recitationID = ref.read(currentRecitationProvider);
    final currentReciter = ref.read(currentReciterProvider);
    var failed = false;
    if (recitationID == null || currentReciter == null) {
      return;
    }
    final album = await _withTilawa(
      await ref.read(
        fetchAlbumProvider(
          chapterNumber: surahID,
          recitationID: recitationID,
          reciter: currentReciter,
        ).future,
      ),
    );
    final savePath = p.join(
      downloadPath!,
      downloadFileName(
        reciterID: album.reciter.id,
        recitationID: album.recitationID,
        surahID: surahID,
      ),
    );
    final cancelToken = ref.read(cancelTokenProvider);
    state = DownloadProgress(count: 0, total: 0, album: album);
    await Dio()
        .download(
          album.url,
          savePath,
          cancelToken: cancelToken,
          onReceiveProgress: (count, total) {
            if (count == total) {
              state = state!.copyWith(
                count: count,
                total: total,
                downloadState: DownloadState.finished,
              );
            }
            if (count < total) {
              state = state!.copyWith(
                count: count,
                total: total,
                downloadState: DownloadState.downloading,
              );
            }
          },
        )
        .whenComplete(() async {
          ref.read(downloadHeightProvider.notifier).state = 0;
          try {
            await writeMetaData(savePath, album);
            ref
              ..invalidate(getLocalAudioProvider)
              ..invalidate(downloadedFilesProvider);
            ref.read(cancelTokenProvider.notifier).state = CancelToken();
          } on Object catch (e) {
            log('[Error Writing metadata]', error: e);
          }
        })
        .catchError((Object e) {
          log('[Error Downloading]', error: e);
          failed = true;
          logError('surah download failed', {
            'surah_id': surahID,
            'reciter_id': album.reciter.id,
            'error_type': e.runtimeType.toString(),
          });
          captureEvent('surah_download_failed', {
            'surah_id': surahID,
            'reciter_id': album.reciter.id,
            'error_type': e.runtimeType.toString(),
          });
          state = state!.copyWith(downloadState: DownloadState.cancelled);
          cancelToken.cancel();
          return Response<dynamic>(
            requestOptions: RequestOptions(),
            statusCode: 500,
          );
        });
    if (!failed) {
      logInfo('surah download completed', {
        'surah_id': surahID,
        'reciter_id': album.reciter.id,
      });
      captureEvent('surah_download_completed', {
        'surah_id': surahID,
        'reciter_id': album.reciter.id,
        'recitation_id': album.recitationID,
      });
    }
    state = null;
  }

  Future<void> download() async {
    final current = ref.read(currentAlbumProvider);
    if (current == null) {
      return;
    }
    final album = await _withTilawa(current);
    final downloadPath = await ref.read(downloadDestinationProvider.future);
    final surahID = ref.read(currentSurahProvider)?.id ?? 0;
    final savePath = p.join(
      downloadPath!,
      downloadFileName(
        reciterID: album.reciter.id,
        recitationID: album.recitationID,
        surahID: surahID,
      ),
    );
    final cancelToken = ref.read(cancelTokenProvider);
    state = DownloadProgress(count: 0, total: 0, album: album);
    await Dio()
        .download(
          album.url,
          savePath,
          cancelToken: cancelToken,
          onReceiveProgress: (count, total) {
            if (count == total) {
              state = state!.copyWith(
                count: count,
                total: total,
                downloadState: DownloadState.finished,
              );
            }
            if (count < total) {
              state = state!.copyWith(
                count: count,
                total: total,
                downloadState: DownloadState.downloading,
              );
            }
          },
        )
        .whenComplete(() async {
          ref.read(downloadHeightProvider.notifier).state = 0;
          try {
            await writeMetaData(savePath, album);
            ref
              ..invalidate(getLocalAudioProvider)
              ..invalidate(downloadedFilesProvider);
          } on Object catch (e) {
            log('[Error Writing metadata]', error: e);
          }
        });
    captureEvent('surah_download_completed', {
      'surah_id': surahID,
      'reciter_id': album.reciter.id,
      'recitation_id': album.recitationID,
    });
    state = null;
  }

  Future<void> writeMetaData(String filePath, Album album) async {
    await MetadataGod.writeMetadata(
      file: filePath,
      metadata: Metadata(
        genre: 'Quran',
        discNumber: album.surah.id,
        title: album.surah.name,
        artist: album.reciter.name,
        album: album.tilawaName,
      ),
    );
  }

  /// [album] with its tilawa name, fetching the reciter's tilawat when the
  /// album came without them (the default reciter has none).
  Future<Album> _withTilawa(Album album) async {
    if (album.tilawaName case final name?) return album.copyWith(tilawa: name);
    try {
      final reciter = await ref.read(
        fetchReciterProvider(id: album.reciter.id).future,
      );
      return album.copyWith(
        tilawa: reciter.moshaf
            .where((m) => m.id == album.recitationID)
            .firstOrNull
            ?.name,
      );
    } on Object catch (e) {
      log('[Tilawa name]', error: e);
      return album;
    }
  }
}
