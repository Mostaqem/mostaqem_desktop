import 'dart:async';
import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';
import 'package:mostaqem/src/core/now_playing/now_playing_manager.dart';
import 'package:mostaqem/src/core/windows_media/mostaqem_media_bindings.g.dart';
import 'package:mostaqem/src/screens/navigation/repository/player_repository.dart';

/// Windows System Media Transport Controls (the media flyout and media keys),
/// through FFI to `mostaqem_media.dll`, built from `native/`.
class WindowsMediaManager implements NowPlayingManager {
  new _();
  static final WindowsMediaManager instance = WindowsMediaManager._();

  /// Sits next to the runner executable, where the Windows build installs it.
  static const _libraryName = 'mostaqem_media.dll';

  MostaqemMediaBindings? _bindings;
  NativeCallable<Void Function(Int32, Int64)>? _callback;
  PlayerNotifier? _playerNotifier;

  @override
  Future<void> init(PlayerNotifier playerNotifier) async {
    _playerNotifier = playerNotifier;
    if (_bindings != null) return;

    final MostaqemMediaBindings bindings;
    try {
      bindings = MostaqemMediaBindings(DynamicLibrary.open(_libraryName));
      // DynamicLibrary.open reports a missing or broken DLL this way.
      // ignore: avoid_catching_errors
    } on ArgumentError catch (e) {
      debugPrint('Media controls unavailable: $e');
      return;
    }

    // A listener callable may be called from any thread: SMTC raises its
    // events on a thread pool thread, and Dart runs _onEvent on this isolate.
    final callback = NativeCallable<Void Function(Int32, Int64)>.listener(
      _onEvent,
    );
    if (!bindings.mostaqem_media_init(callback.nativeFunction)) {
      callback.close();
      debugPrint('Media controls unavailable: SMTC could not attach');
      return;
    }
    _bindings = bindings;
    _callback = callback;
  }

  void _onEvent(int event, int value) {
    final player = _playerNotifier;
    if (player == null) return;
    switch (MostaqemMediaEvent.fromValue(event)) {
      case .MOSTAQEM_MEDIA_EVENT_PLAY:
        unawaited(player.player.play());
      case .MOSTAQEM_MEDIA_EVENT_PAUSE:
        unawaited(player.player.pause());
      case .MOSTAQEM_MEDIA_EVENT_NEXT:
        unawaited(player.playNext());
      case .MOSTAQEM_MEDIA_EVENT_PREVIOUS:
        unawaited(player.playPrevious());
      case .MOSTAQEM_MEDIA_EVENT_SEEK:
        unawaited(player.handleSeek(Duration(milliseconds: value)));
    }
  }

  @override
  void updateMetadata({
    required String title,
    required String artist,
    Duration? duration,
    String? artworkUrl,
  }) {
    final bindings = _bindings;
    if (bindings == null) return;
    using((arena) {
      bindings.mostaqem_media_update_metadata(
        title.toNativeUtf8(allocator: arena).cast(),
        artist.toNativeUtf8(allocator: arena).cast(),
        artworkUrl == null
            ? nullptr
            : artworkUrl.toNativeUtf8(allocator: arena).cast(),
        duration?.inMilliseconds ?? 0,
      );
    });
  }

  @override
  void updatePlaybackState({required bool isPlaying}) {
    _bindings?.mostaqem_media_update_playback_state(isPlaying);
  }

  @override
  void updatePosition({
    required Duration position,
    required Duration duration,
  }) {
    _bindings?.mostaqem_media_update_position(
      position.inMilliseconds,
      duration.inMilliseconds,
    );
  }

  /// Detaches from the system controls. Safe to call more than once.
  void dispose() {
    // Native code stops calling back before this returns, so the callable can
    // be closed right after.
    _bindings?.mostaqem_media_dispose();
    _callback?.close();
    _bindings = null;
    _callback = null;
    _playerNotifier = null;
  }
}
