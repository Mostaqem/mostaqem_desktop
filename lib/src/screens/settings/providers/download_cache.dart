import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:macos_secure_bookmarks/macos_secure_bookmarks.dart';
import 'package:mostaqem/src/shared/cache/cache_helper.dart';
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'download_cache.g.dart';

const _bookmarkKey = 'download_bookmark';

@Riverpod(keepAlive: true)
Future<String?> downloadDestination(Ref ref) async {
  final cache = ref.watch(downloadCacheProvider);

  if (cache != null) {
    if (!Platform.isMacOS) return cache;
    final resolved = await _resolveMacBookmark();
    if (resolved != null) return resolved;
  }

  // getDownloadsDirectory is null on Linux without an XDG download dir.
  final downloadPath =
      await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();

  return downloadPath.path;
}

/// The sandbox forgets a picked folder on restart, so it is reopened through
/// its security-scoped bookmark. Null when there is none or it no longer
/// resolves, which falls back to the default folder.
Future<String?> _resolveMacBookmark() async {
  final stored = CacheHelper.getString(_bookmarkKey);
  if (stored == null) return null;
  try {
    final resolution = await SecureBookmarks().resolve(
      id: 'download',
      bookmarkBytes: base64Decode(stored),
    );
    if (resolution.stale) {
      await CacheHelper.setString(
        _bookmarkKey,
        base64Encode(resolution.refreshedBookmark!),
      );
    }
    return resolution.path;
  } on UnresolvableBookmark catch (e) {
    log('[Download folder bookmark]', error: e);
    return null;
  }
}

@Riverpod(keepAlive: true)
class DownloadCache extends _$DownloadCache {
  @override
  String? build() {
    final cachedPath = CacheHelper.getString('download');

    if (cachedPath != null) {
      return cachedPath;
    }

    return null;
  }

  Future<void> changePath({required String path}) async {
    if (Platform.isMacOS) {
      // Minted while the picker's grant is live; throws before saving the path.
      final mint = await SecureBookmarks().mint(Directory(path));
      await CacheHelper.setString(_bookmarkKey, base64Encode(mint.bookmark));
    }
    state = path;
    await CacheHelper.setString('download', path);
  }
}
