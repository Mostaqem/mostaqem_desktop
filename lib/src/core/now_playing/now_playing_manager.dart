import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:mostaqem/src/core/windows_media/windows_media_manager.dart';
import 'package:mostaqem/src/screens/navigation/repository/player_repository.dart';

/// The system "now playing" controls: macOS Now Playing and Windows SMTC.
abstract interface class NowPlayingManager {
  /// The implementation for this platform: FFI on Windows, a method channel
  /// to the runner on macOS.
  static NowPlayingManager get instance => Platform.isWindows
      ? WindowsMediaManager.instance
      : MacNowPlayingManager.instance;

  Future<void> init(PlayerNotifier playerNotifier);

  void updateMetadata({
    required String title,
    required String artist,
    Duration? duration,
    String? artworkUrl,
  });

  void updatePlaybackState({required bool isPlaying});

  void updatePosition({required Duration position, required Duration duration});
}

/// macOS Now Playing, through method channels to `MainFlutterWindow.swift`.
class MacNowPlayingManager implements NowPlayingManager {
  new _();
  static final MacNowPlayingManager instance = MacNowPlayingManager._();

  static const _channel = MethodChannel('now_playing');
  static const _eventsChannel = MethodChannel('now_playing_events');

  bool _initialized = false;
  PlayerNotifier? _playerNotifier;

  @override
  Future<void> init(PlayerNotifier playerNotifier) async {
    if (_initialized) return;

    _playerNotifier = playerNotifier;

    _eventsChannel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'onPlay':
          await _playerNotifier?.player.play();
        case 'onPause':
          await _playerNotifier?.player.pause();
        case 'onPlayPause':
          await _playerNotifier?.handlePlayPause();
        case 'onNext':
          await _playerNotifier?.playNext();
        case 'onPrevious':
          await _playerNotifier?.playPrevious();
        case 'onSeek':
          final positionMs = call.arguments as int;
          await _playerNotifier?.handleSeek(Duration(milliseconds: positionMs));
      }
    });

    _initialized = true;
  }

  @override
  void updateMetadata({
    required String title,
    required String artist,
    Duration? duration,
    String? artworkUrl,
  }) {
    unawaited(
      _channel.invokeMethod('updateMetadata', {
        'title': title,
        'artist': artist,
        if (duration != null) 'duration': duration.inMilliseconds,
        'artworkUrl': ?artworkUrl,
      }),
    );
  }

  @override
  void updatePlaybackState({required bool isPlaying}) {
    unawaited(
      _channel.invokeMethod('updatePlaybackState', {'isPlaying': isPlaying}),
    );
  }

  @override
  void updatePosition({
    required Duration position,
    required Duration duration,
  }) {
    unawaited(
      _channel.invokeMethod('updatePosition', {
        'position': position.inMilliseconds,
        'duration': duration.inMilliseconds,
      }),
    );
  }
}
