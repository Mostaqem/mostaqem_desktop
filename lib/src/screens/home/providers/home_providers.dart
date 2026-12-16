// Parses untyped JSON from the Quran APIs.
// ignore_for_file: avoid_dynamic_calls, inference_failure_on_untyped_parameter

import 'dart:async';

import 'package:dio/dio.dart' show Options;
import 'package:flutter_riverpod/flutter_riverpod.dart'
    show Notifier, NotifierProvider;
import 'package:material_ui/material_ui.dart';
import 'package:mostaqem/src/core/dio/apis.dart';
import 'package:mostaqem/src/core/dio/dio_helper.dart';
import 'package:mostaqem/src/core/env/env.dart';
import 'package:mostaqem/src/core/utils/arabic_normalizer.dart';
import 'package:mostaqem/src/screens/home/data/surah.dart';
import 'package:mostaqem/src/screens/navigation/data/album.dart';
import 'package:mostaqem/src/screens/navigation/repository/lyrics.dart';
import 'package:mostaqem/src/screens/navigation/widgets/providers/playing_provider.dart';
import 'package:mostaqem/src/screens/offline/repository/offline_repository.dart';
import 'package:mostaqem/src/screens/reciters/data/reciters_data.dart';
import 'package:mostaqem/src/screens/reciters/providers/default_reciter.dart';
import 'package:mostaqem/src/screens/reciters/providers/reciters_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'home_providers.g.dart';

/// Fetches all the chapters
@Riverpod(keepAlive: true)
Future<List<Surah>> fetchAllChapters(Ref ref) async {
  final response = await ref
      .read(dioHelperProvider)
      .getHTTP('/suwar', baseAPI: APIs.mp3QuranAPI);

  final surahs = response.data['suwar']
      .map<Surah>((e) => Surah.fromJson(e as Map<String, Object?>))
      .toList();

  return surahs;
}

@riverpod
Future<List<Surah>> searchChapters(Ref ref, {String? query}) async {
  final surahs = await ref.read(fetchAllChaptersProvider.future);
  if (query == null || query.isEmpty) {
    return surahs;
  }
  final normalizedQuery = normalizeArabic(query.toLowerCase());
  final existingSurahs = surahs
      .where(
        (surah) =>
            normalizeArabic(surah.name.toLowerCase()).contains(normalizedQuery),
      )
      .toList();

  return existingSurahs;
}

/// Fetches chapter by [id]
@Riverpod(keepAlive: true)
Future<Surah> fetchChapterById(Ref ref, {required int id}) async {
  final surahs = await ref.read(fetchAllChaptersProvider.future);
  final existingSurah = surahs.where((surah) => surah.id == id).single;

  return existingSurah;
}

/// Fetches audio for chapter by [chapterNumber] and [reciter]
@Riverpod(keepAlive: true)
Future<({String url, int recitationID})> fetchAudioForChapter(
  Ref ref, {
  required int chapterNumber,
  Reciter? reciter,
  int? recitationID,
}) async {
  final defaultReciter = ref.watch(defaultReciterProvider);
  var effectiveReciter = reciter ?? defaultReciter;

  // If moshaf is empty, fetch full reciter data from API
  if (effectiveReciter.moshaf.isEmpty) {
    effectiveReciter = await ref.read(
      fetchReciterProvider(id: effectiveReciter.id).future,
    );
  }

  final surahNumber = surahIdTo3Digits(chapterNumber);

  final moshaf = effectiveReciter.moshaf.firstWhere(
    (m) => m.id == recitationID,
    orElse: () => effectiveReciter.moshaf.first,
  );

  final url = '${moshaf.server}$surahNumber.mp3';

  return (url: url, recitationID: moshaf.id);
}

@Riverpod(keepAlive: true)
Future<Album> fetchAlbum(
  Ref ref, {
  required int chapterNumber,
  int? recitationID,
  Reciter? reciter,
}) async {
  final effectiveReciter = reciter ?? ref.watch(defaultReciterProvider);

  final audio = await ref.read(
    fetchAudioForChapterProvider(
      chapterNumber: chapterNumber,
      reciter: effectiveReciter,
      recitationID: recitationID,
    ).future,
  );

  final surah = await ref.read(
    fetchChapterByIdProvider(id: chapterNumber).future,
  );

  return Album(
    surah: surah,
    reciter: effectiveReciter!,
    url: audio.url,
    recitationID: audio.recitationID,
  );
}

/// Fetches the next chapter
@riverpod
Future<Surah?> fetchNextSurah(Ref ref) async {
  final isLocalAudio = ref.watch(isLocalProvider);
  if (isLocalAudio) {
    final currentPlayer = ref.watch(currentAlbumProvider);
    final audios = ref.read(getLocalAudioProvider).value;
    final currentIndex = audios!.indexWhere((e) => e == currentPlayer);
    if (currentIndex == audios.length - 1) {
      return null;
    }
    return audios[currentIndex + 1].surah;
  }
  final currentSurahID = ref.watch(currentSurahProvider)!.id;
  if (currentSurahID < 113) {
    return await ref.read(
      fetchChapterByIdProvider(id: currentSurahID + 1).future,
    );
  }
  return await ref.read(fetchChapterByIdProvider(id: 1).future);
}

// Riverpod 3 retries failed providers 10x by default: that kept the UI on the
// skeleton for ~40s and burned 10 Unsplash requests per failure (50/h quota).
// Retrying is left to the user's retry/next button instead.
Duration? _noRetry(int retryCount, Object error) => null;

/// Random Unsplash background for fullscreen. Keeps [_buffer] more images
/// downloaded and decoded ahead, so [next] swaps without a loader.
@Riverpod(keepAlive: true, retry: _noRetry)
class FetchRandomImage extends _$FetchRandomImage {
  static const _buffer = 1;
  static const _imageIdleTimeout = Duration(seconds: 15);
  final _queue = <_PendingImage>[];
  Size? _queueSize;
  var _refilling = false;
  var _seq = 0;

  @override
  Future<String> build() async {
    _queue.clear();
    final id = ++_seq;
    final urls = await _fetchUrls(_buffer + 1);
    _queue.addAll(urls.skip(1).map(_PendingImage.new));
    await _wait(_PendingImage(urls.first), id);
    return urls.first;
  }

  Future<void> next() async {
    if (_queue.isEmpty) return ref.invalidateSelf();
    final img = _queue.removeAt(0);
    // Window moved to another monitor: re-crop the rest for the new size.
    if (_displaySize() != _queueSize) _queue.clear();
    unawaited(_refill());
    final id = ++_seq;
    final ok = await _wait(img, id);
    if (id != _seq) return;
    // Stalled or broken prefetch: skip it rather than show a blank image.
    if (!ok) return await next();
    state = AsyncData(img.url);
  }

  /// Waits for [img] while publishing its download progress to
  /// [nextImageProgressProvider], unless a newer request (id) took over.
  Future<bool> _wait(_PendingImage img, int id) async {
    final progress = ref.read(nextImageProgressProvider.notifier);
    void report() {
      if (id == _seq) progress.report(img.progress.value);
    }

    img.progress.addListener(report);
    report();
    try {
      return await img.ready;
    } finally {
      img.progress.removeListener(report);
      if (id == _seq) progress.report(null);
    }
  }

  Future<void> _refill() async {
    if (_refilling || _queue.length >= _buffer) return;
    _refilling = true;
    try {
      final urls = await _fetchUrls(_buffer - _queue.length);
      _queue.addAll(urls.map(_PendingImage.new));
    } on Object catch (e) {
      // Next click falls back to invalidateSelf when the queue is empty.
      debugPrint('Background image prefetch failed: $e');
    } finally {
      _refilling = false;
    }
  }

  Future<List<String>> _fetchUrls(int count) async {
    final size = _displaySize();
    final request = await ref
        .read(dioHelperProvider)
        .getHTTP(
          '/photos/random?collections=mCxOIZM8G8A'
          '&topics=6sMVjTLSkeQ,mqgMJzgvG_U&content_filter=low&count=$count',
          baseAPI: APIs.unsplashAPI,
          options: Options(
            headers: {
              'Authorization': 'Client-ID ${Constants.unsplashAccessKey}',
            },
          ),
        );
    _queueSize = size;
    // Unsplash crops server-side to the monitor shape (imgix params on raw).
    final w = size.width.round();
    final h = size.height.round();
    return (request.data as List)
        .map((e) => '${e['urls']['raw']}&w=$w&h=$h&fit=crop&q=80')
        .toList();
  }

  /// Physical size of the monitor the app window is on now, long side capped.
  static Size _displaySize() {
    final view = WidgetsBinding.instance.platformDispatcher.views.first;
    // view.display throws if the desktop embedder never reported the monitor,
    // and some embedders report it smaller than reality. The window's own
    // physical size is always right in fullscreen, so take the larger one.
    var size = view.physicalSize;
    try {
      final display = view.display.size;
      if (display.longestSide > size.longestSide) size = display;
    } on Object catch (_) {
      // No display info on this platform: keep the window size.
    }
    if (size.isEmpty) size = const Size(1920, 1080);
    // shortcut: 4K cap keeps 3 decoded images under ImageCache's 100 MB;
    // raise imageCache.maximumSizeBytes to support 5K+ monitors.
    const maxSide = 3840.0;
    final scale = maxSide / size.longestSide;
    return scale < 1 ? size * scale : size;
  }

  /// Downloads and decodes [url] into the ImageCache, like precacheImage.
  /// Completes false on error or when no bytes arrive for
  /// [_imageIdleTimeout], so a stalled download never blocks [next].
  /// [progress] gets the downloaded fraction (null while unknown).
  static Future<bool> _warm(String url, ValueNotifier<double?> progress) {
    final done = Completer<bool>();
    final image = NetworkImage(url);
    final stream = image.resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    Timer? idle;
    void finish({required bool ok}) {
      idle?.cancel();
      if (ok) progress.value = 1;
      if (!done.isCompleted) done.complete(ok);
      stream.removeListener(listener);
      // NetworkImage can't cancel its socket; at least free the cache slot.
      if (!ok) unawaited(image.evict());
    }

    void restartIdle() {
      idle?.cancel();
      idle = Timer(_imageIdleTimeout, () => finish(ok: false));
    }

    listener = ImageStreamListener(
      (_, _) => finish(ok: true),
      onChunk: (e) {
        restartIdle();
        final total = e.expectedTotalBytes;
        progress.value = total == null || total <= 0
            ? null
            : (e.cumulativeBytesLoaded / total).clamp(0.0, 1.0);
      },
      onError: (_, _) => finish(ok: false),
    );
    restartIdle();
    stream.addListener(listener);
    return done.future;
  }
}

/// A background image being downloaded and decoded ahead of display.
class _PendingImage {
  new(this.url) {
    ready = FetchRandomImage._warm(url, progress);
  }

  final String url;
  final progress = ValueNotifier<double?>(null);
  late final Future<bool> ready;
}

/// Download progress (0..1, null while unknown or idle) of the background
/// image [FetchRandomImage] is waiting on, for the "change image" button.
final nextImageProgressProvider = NotifierProvider<NextImageProgress, double?>(
  NextImageProgress.new,
);

class NextImageProgress extends Notifier<double?> {
  @override
  double? build() => null;

  // ignore: use_setters_to_change_properties, state is the public read side.
  void report(double? value) => state = value;
}

@riverpod
Future<String?> fetchSurahLyrics(
  Ref ref, {
  required int surahID,
  required int recitationID,
}) async {
  final request = await ref
      .watch(dioHelperProvider)
      .getHTTP('/audio/lrc?surah_id=$surahID&tilawa_id=$recitationID');
  return request.data?['data']?['lrc_content'];
}

@riverpod
Future<List<AyahTiming>> fetchAyahTiming(
  Ref ref, {
  required int surahID,
  required int reciterID,
}) async {
  final request = await ref
      .watch(dioHelperProvider)
      .getHTTP(
        '/ayat_timing?surah=$surahID&read=$reciterID',
        baseAPI: APIs.mp3QuranAPI,
      );
  final data = request.data as List;

  final timings = data
      .map(
        (e) => AyahTiming(
          ayah: e['ayah'] as int,
          startTime: e['start_time'] as int,
          endTime: e['end_time'] as int,
        ),
      )
      .toList();
  return timings;
}

@riverpod
Future<List<Surah>> fetchRandomSurahs(
  Ref ref, {
  required int limit,
  int? reciterID,
}) async {
  final response = await ref
      .read(dioHelperProvider)
      .getHTTP('/audio/random?limit=$limit}');

  return response.data['data']
      .map<Surah>((e) => Surah.fromJson(e['surah'] as Map<String, Object?>))
      .toList();
}

@riverpod
Future<Color?> getImageColor(Ref ref) async {
  if (!isProduction) return null;
  final imageUrl = await ref.watch(fetchRandomImageProvider.future);
  final scheme = await ColorScheme.fromImageProvider(
    provider: NetworkImage(imageUrl),
    brightness: Brightness.dark,
  );
  return scheme.primary;
}

@riverpod
class ShowControls extends _$ShowControls {
  @override
  bool build() {
    return true;
  }

  void show() => state = true;
  void hide() => state = false;
}

String surahIdTo3Digits(int id) {
  return id.toString().padLeft(3, '0');
}
