#define MOSTAQEM_MEDIA_BUILD
#include "mostaqem_media.h"

#include <windows.h>
#include <unknwn.h>  // Classic COM support in C++/WinRT, needed for the SMTC interop.

#include <systemmediatransportcontrolsinterop.h>

#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Media.h>
#include <winrt/Windows.Storage.Streams.h>

#include <chrono>
#include <cwchar>
#include <iterator>
#include <mutex>
#include <string_view>

namespace {

using winrt::Windows::Foundation::TimeSpan;
using winrt::Windows::Foundation::Uri;
using winrt::Windows::Media::MediaPlaybackStatus;
using winrt::Windows::Media::MediaPlaybackType;
using winrt::Windows::Media::PlaybackPositionChangeRequestedEventArgs;
using winrt::Windows::Media::SystemMediaTransportControls;
using winrt::Windows::Media::SystemMediaTransportControlsButton;
using winrt::Windows::Media::SystemMediaTransportControlsButtonPressedEventArgs;
using winrt::Windows::Media::SystemMediaTransportControlsTimelineProperties;
using winrt::Windows::Storage::Streams::RandomAccessStreamReference;

// The class name Flutter's Windows runner registers for its top-level window.
constexpr wchar_t kFlutterWindowClass[] = L"FLUTTER_RUNNER_WIN32_WINDOW";

struct State {
  SystemMediaTransportControls smtc{nullptr};
  winrt::event_token button_token{};
  winrt::event_token seek_token{};
  int64_t position_ms = 0;
  int64_t duration_ms = 0;
};

// Touched only from the thread that calls the API (Dart's UI thread).
State* g_state = nullptr;

// Read from SMTC worker threads, so it has its own lock. Holding the lock
// while calling lets dispose guarantee no call is in flight once it returns.
std::mutex g_callback_mutex;
MostaqemMediaCallback g_callback = nullptr;

void Emit(MostaqemMediaEvent event, int64_t value = 0) {
  std::lock_guard<std::mutex> lock(g_callback_mutex);
  if (g_callback) g_callback(static_cast<int32_t>(event), value);
}

TimeSpan Ms(int64_t ms) {
  return std::chrono::duration_cast<TimeSpan>(std::chrono::milliseconds(ms));
}

winrt::hstring ToHString(const char* utf8) {
  return utf8 ? winrt::to_hstring(std::string_view(utf8)) : winrt::hstring();
}

// The visible Flutter window that belongs to this process.
HWND FindFlutterWindow() {
  struct Search {
    DWORD pid;
    HWND found;
  } search{GetCurrentProcessId(), nullptr};

  EnumWindows(
      [](HWND hwnd, LPARAM param) -> BOOL {
        auto* s = reinterpret_cast<Search*>(param);
        DWORD pid = 0;
        GetWindowThreadProcessId(hwnd, &pid);
        if (pid != s->pid) return TRUE;
        wchar_t name[64] = {};
        GetClassNameW(hwnd, name, static_cast<int>(std::size(name)));
        if (wcscmp(name, kFlutterWindowClass) != 0) return TRUE;
        s->found = hwnd;
        return FALSE;
      },
      reinterpret_cast<LPARAM>(&search));
  return search.found;
}

void PushTimeline() {
  SystemMediaTransportControlsTimelineProperties timeline;
  timeline.StartTime(Ms(0));
  timeline.MinSeekTime(Ms(0));
  timeline.EndTime(Ms(g_state->duration_ms));
  timeline.MaxSeekTime(Ms(g_state->duration_ms));
  timeline.Position(Ms(g_state->position_ms));
  g_state->smtc.UpdateTimelineProperties(timeline);
}

void Detach() {
  if (!g_state) return;
  try {
    g_state->smtc.ButtonPressed(g_state->button_token);
    g_state->smtc.PlaybackPositionChangeRequested(g_state->seek_token);
    g_state->smtc.DisplayUpdater().ClearAll();
    g_state->smtc.IsEnabled(false);
  } catch (const winrt::hresult_error&) {
    // Shutting down: nothing useful to do.
  }
  delete g_state;
  g_state = nullptr;
}

}  // namespace

extern "C" {

bool mostaqem_media_init(MostaqemMediaCallback callback) {
  {
    std::lock_guard<std::mutex> lock(g_callback_mutex);
    g_callback = callback;
  }
  if (g_state) return true;

  HWND window = FindFlutterWindow();
  if (!window) return false;

  try {
    // Dart's UI thread is the runner's main thread, which already joined a
    // single-threaded apartment; this only matters if that ever changes.
    const HRESULT hr = CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
    (void)hr;  // S_FALSE or RPC_E_CHANGED_MODE: COM is already usable.

    auto interop = winrt::get_activation_factory<
        SystemMediaTransportControls, ISystemMediaTransportControlsInterop>();
    SystemMediaTransportControls smtc{nullptr};
    winrt::check_hresult(interop->GetForWindow(
        window, winrt::guid_of<SystemMediaTransportControls>(),
        winrt::put_abi(smtc)));

    smtc.IsEnabled(true);
    smtc.IsPlayEnabled(true);
    smtc.IsPauseEnabled(true);
    smtc.IsStopEnabled(true);
    smtc.IsNextEnabled(true);
    smtc.IsPreviousEnabled(true);
    smtc.PlaybackStatus(MediaPlaybackStatus::Closed);

    auto* state = new State();
    state->smtc = smtc;
    state->button_token = smtc.ButtonPressed(
        [](const SystemMediaTransportControls&,
           const SystemMediaTransportControlsButtonPressedEventArgs& args) {
          switch (args.Button()) {
            case SystemMediaTransportControlsButton::Play:
              Emit(MOSTAQEM_MEDIA_EVENT_PLAY);
              break;
            case SystemMediaTransportControlsButton::Pause:
            case SystemMediaTransportControlsButton::Stop:
              Emit(MOSTAQEM_MEDIA_EVENT_PAUSE);
              break;
            case SystemMediaTransportControlsButton::Next:
              Emit(MOSTAQEM_MEDIA_EVENT_NEXT);
              break;
            case SystemMediaTransportControlsButton::Previous:
              Emit(MOSTAQEM_MEDIA_EVENT_PREVIOUS);
              break;
            default:
              break;
          }
        });
    state->seek_token = smtc.PlaybackPositionChangeRequested(
        [](const SystemMediaTransportControls&,
           const PlaybackPositionChangeRequestedEventArgs& args) {
          const auto ms = std::chrono::duration_cast<std::chrono::milliseconds>(
                              args.RequestedPlaybackPosition())
                              .count();
          Emit(MOSTAQEM_MEDIA_EVENT_SEEK, static_cast<int64_t>(ms));
        });
    g_state = state;
    return true;
  } catch (const winrt::hresult_error&) {
    return false;
  }
}

void mostaqem_media_update_metadata(const char* title, const char* artist,
                                    const char* artwork_url,
                                    int64_t duration_ms) {
  if (!g_state) return;
  try {
    auto updater = g_state->smtc.DisplayUpdater();
    updater.Type(MediaPlaybackType::Music);
    auto music = updater.MusicProperties();
    if (title) music.Title(ToHString(title));
    if (artist) {
      music.Artist(ToHString(artist));
      music.AlbumArtist(ToHString(artist));
    }
    if (artwork_url && *artwork_url) {
      updater.Thumbnail(
          RandomAccessStreamReference::CreateFromUri(Uri(ToHString(artwork_url))));
    }
    updater.Update();

    if (duration_ms > 0) {
      g_state->duration_ms = duration_ms;
      PushTimeline();
    }
  } catch (const winrt::hresult_error&) {
    // A bad artwork URI or a busy SMTC: keep playing, the flyout just lags.
  }
}

void mostaqem_media_update_playback_state(bool is_playing) {
  if (!g_state) return;
  try {
    g_state->smtc.PlaybackStatus(is_playing ? MediaPlaybackStatus::Playing
                                            : MediaPlaybackStatus::Paused);
  } catch (const winrt::hresult_error&) {
  }
}

void mostaqem_media_update_position(int64_t position_ms, int64_t duration_ms) {
  if (!g_state) return;
  g_state->position_ms = position_ms;
  g_state->duration_ms = duration_ms;
  try {
    PushTimeline();
  } catch (const winrt::hresult_error&) {
  }
}

void mostaqem_media_dispose(void) {
  {
    std::lock_guard<std::mutex> lock(g_callback_mutex);
    g_callback = nullptr;
  }
  Detach();
}

}  // extern "C"
