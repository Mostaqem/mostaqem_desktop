#include "media_controls.h"

#include <flutter/standard_method_codec.h>
#include <systemmediatransportcontrolsinterop.h>

#include <winrt/Windows.Foundation.Collections.h>
#include <winrt/Windows.Storage.Streams.h>

#include <chrono>

namespace {

using winrt::Windows::Foundation::TimeSpan;
using winrt::Windows::Media::MediaPlaybackStatus;
using winrt::Windows::Media::MediaPlaybackType;
using winrt::Windows::Media::PlaybackPositionChangeRequestedEventArgs;
using winrt::Windows::Media::SystemMediaTransportControls;
using winrt::Windows::Media::SystemMediaTransportControlsButton;
using winrt::Windows::Media::SystemMediaTransportControlsButtonPressedEventArgs;
using winrt::Windows::Media::SystemMediaTransportControlsTimelineProperties;

const std::string* GetString(const flutter::EncodableMap& map,
                             const char* key) {
  auto it = map.find(flutter::EncodableValue(key));
  if (it == map.end()) return nullptr;
  return std::get_if<std::string>(&it->second);
}

// Dart ints arrive as int32 or int64 depending on their size.
bool GetInt(const flutter::EncodableMap& map, const char* key, int64_t* out) {
  auto it = map.find(flutter::EncodableValue(key));
  if (it == map.end()) return false;
  if (auto v = std::get_if<int32_t>(&it->second)) {
    *out = *v;
    return true;
  }
  if (auto v = std::get_if<int64_t>(&it->second)) {
    *out = *v;
    return true;
  }
  return false;
}

TimeSpan Ms(int64_t ms) {
  return std::chrono::duration_cast<TimeSpan>(std::chrono::milliseconds(ms));
}

}  // namespace

MediaControls::MediaControls(HWND window, flutter::BinaryMessenger* messenger)
    : window_(window) {
  const auto& codec = flutter::StandardMethodCodec::GetInstance();
  channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      messenger, "now_playing", &codec);
  events_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      messenger, "now_playing_events", &codec);

  try {
    auto interop = winrt::get_activation_factory<
        SystemMediaTransportControls, ISystemMediaTransportControlsInterop>();
    winrt::check_hresult(interop->GetForWindow(
        window, winrt::guid_of<SystemMediaTransportControls>(),
        winrt::put_abi(smtc_)));
  } catch (const winrt::hresult_error&) {
    smtc_ = nullptr;  // No SMTC on this system: calls from Dart become no-ops.
  }

  channel_->SetMethodCallHandler([this](const auto& call, auto result) {
    HandleMethodCall(call, std::move(result));
  });

  if (!smtc_) return;

  smtc_.IsEnabled(true);
  smtc_.IsPlayEnabled(true);
  smtc_.IsPauseEnabled(true);
  smtc_.IsStopEnabled(true);
  smtc_.IsNextEnabled(true);
  smtc_.IsPreviousEnabled(true);
  smtc_.PlaybackStatus(MediaPlaybackStatus::Closed);

  button_token_ = smtc_.ButtonPressed(
      [this](const SystemMediaTransportControls&,
             const SystemMediaTransportControlsButtonPressedEventArgs& args) {
        switch (args.Button()) {
          case SystemMediaTransportControlsButton::Play:
            QueueEvent("onPlay", flutter::EncodableValue());
            break;
          case SystemMediaTransportControlsButton::Pause:
          case SystemMediaTransportControlsButton::Stop:
            QueueEvent("onPause", flutter::EncodableValue());
            break;
          case SystemMediaTransportControlsButton::Next:
            QueueEvent("onNext", flutter::EncodableValue());
            break;
          case SystemMediaTransportControlsButton::Previous:
            QueueEvent("onPrevious", flutter::EncodableValue());
            break;
          default:
            break;
        }
      });

  seek_token_ = smtc_.PlaybackPositionChangeRequested(
      [this](const SystemMediaTransportControls&,
             const PlaybackPositionChangeRequestedEventArgs& args) {
        auto ms = std::chrono::duration_cast<std::chrono::milliseconds>(
                      args.RequestedPlaybackPosition())
                      .count();
        QueueEvent("onSeek", flutter::EncodableValue(static_cast<int64_t>(ms)));
      });
}

MediaControls::~MediaControls() {
  channel_->SetMethodCallHandler(nullptr);
  if (!smtc_) return;
  try {
    smtc_.ButtonPressed(button_token_);
    smtc_.PlaybackPositionChangeRequested(seek_token_);
    smtc_.DisplayUpdater().ClearAll();
    smtc_.IsEnabled(false);
  } catch (const winrt::hresult_error&) {
    // Shutting down: nothing useful to do, and destructors must not throw.
  }
}

void MediaControls::HandleMethodCall(
    const flutter::MethodCall<flutter::EncodableValue>& call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  const auto* args = std::get_if<flutter::EncodableMap>(call.arguments());
  if (!args) {
    result->Error("bad_args", "Expected a map of arguments");
    return;
  }
  if (!smtc_) {
    result->Success();
    return;
  }

  try {
    const auto& method = call.method_name();
    if (method == "updateMetadata") {
      UpdateMetadata(*args);
    } else if (method == "updatePlaybackState") {
      UpdatePlaybackState(*args);
    } else if (method == "updatePosition") {
      UpdatePosition(*args);
    } else {
      result->NotImplemented();
      return;
    }
    result->Success();
  } catch (const winrt::hresult_error& e) {
    result->Error("smtc_error", winrt::to_string(e.message()));
  }
}

void MediaControls::UpdateMetadata(const flutter::EncodableMap& args) {
  auto updater = smtc_.DisplayUpdater();
  updater.Type(MediaPlaybackType::Music);
  auto music = updater.MusicProperties();
  if (auto title = GetString(args, "title")) {
    music.Title(winrt::to_hstring(*title));
  }
  if (auto artist = GetString(args, "artist")) {
    music.Artist(winrt::to_hstring(*artist));
    music.AlbumArtist(winrt::to_hstring(*artist));
  }
  if (auto artwork = GetString(args, "artworkUrl")) {
    updater.Thumbnail(
        winrt::Windows::Storage::Streams::RandomAccessStreamReference::
            CreateFromUri(winrt::Windows::Foundation::Uri(
                winrt::to_hstring(*artwork))));
  }
  updater.Update();

  int64_t duration = 0;
  if (GetInt(args, "duration", &duration)) {
    duration_ms_ = duration;
    PushTimeline();
  }
}

void MediaControls::UpdatePlaybackState(const flutter::EncodableMap& args) {
  auto it = args.find(flutter::EncodableValue("isPlaying"));
  const bool* playing =
      it == args.end() ? nullptr : std::get_if<bool>(&it->second);
  if (!playing) return;
  smtc_.PlaybackStatus(*playing ? MediaPlaybackStatus::Playing
                                : MediaPlaybackStatus::Paused);
}

void MediaControls::UpdatePosition(const flutter::EncodableMap& args) {
  GetInt(args, "position", &position_ms_);
  GetInt(args, "duration", &duration_ms_);
  PushTimeline();
}

void MediaControls::PushTimeline() {
  SystemMediaTransportControlsTimelineProperties timeline;
  timeline.StartTime(Ms(0));
  timeline.MinSeekTime(Ms(0));
  timeline.EndTime(Ms(duration_ms_));
  timeline.MaxSeekTime(Ms(duration_ms_));
  timeline.Position(Ms(position_ms_));
  smtc_.UpdateTimelineProperties(timeline);
}

void MediaControls::QueueEvent(std::string method,
                               flutter::EncodableValue argument) {
  {
    std::lock_guard<std::mutex> lock(pending_mutex_);
    pending_.emplace_back(std::move(method), std::move(argument));
  }
  PostMessage(window_, kDispatchMessage, 0, 0);
}

void MediaControls::DispatchPendingEvents() {
  std::vector<std::pair<std::string, flutter::EncodableValue>> pending;
  {
    std::lock_guard<std::mutex> lock(pending_mutex_);
    pending.swap(pending_);
  }
  for (auto& [method, argument] : pending) {
    events_->InvokeMethod(
        method, std::make_unique<flutter::EncodableValue>(std::move(argument)));
  }
}
