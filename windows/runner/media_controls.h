#ifndef RUNNER_MEDIA_CONTROLS_H_
#define RUNNER_MEDIA_CONTROLS_H_

#include <flutter/binary_messenger.h>
#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <windows.h>
#include <unknwn.h>  // Classic COM support in C++/WinRT, needed for the SMTC interop.

#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Media.h>

#include <memory>
#include <mutex>
#include <string>
#include <vector>

// Windows System Media Transport Controls (the media flyout and media keys),
// driven from Dart over the same channels as the macOS Now Playing bridge:
//   "now_playing"        Dart -> native: updateMetadata, updatePlaybackState,
//                        updatePosition
//   "now_playing_events" native -> Dart: onPlay, onPause, onPlayPause, onNext,
//                        onPrevious, onSeek
class MediaControls {
 public:
  // Message posted to |window| when a button press needs forwarding to Dart.
  // The SMTC raises its events on a background thread, but Flutter channels
  // must be used on the platform thread.
  static constexpr UINT kDispatchMessage = WM_APP + 0x4D43;

  MediaControls(HWND window, flutter::BinaryMessenger* messenger);
  ~MediaControls();

  MediaControls(const MediaControls&) = delete;
  MediaControls& operator=(const MediaControls&) = delete;

  // Sends pending button presses to Dart. Call on the platform thread when
  // |kDispatchMessage| arrives.
  void DispatchPendingEvents();

 private:
  void HandleMethodCall(
      const flutter::MethodCall<flutter::EncodableValue>& call,
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);

  void UpdateMetadata(const flutter::EncodableMap& args);
  void UpdatePlaybackState(const flutter::EncodableMap& args);
  void UpdatePosition(const flutter::EncodableMap& args);
  void PushTimeline();
  void QueueEvent(std::string method, flutter::EncodableValue argument);

  HWND window_;
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> events_;

  winrt::Windows::Media::SystemMediaTransportControls smtc_{nullptr};
  winrt::event_token button_token_{};
  winrt::event_token seek_token_{};

  int64_t position_ms_ = 0;
  int64_t duration_ms_ = 0;

  std::mutex pending_mutex_;
  std::vector<std::pair<std::string, flutter::EncodableValue>> pending_;
};

#endif  // RUNNER_MEDIA_CONTROLS_H_
