// C API for the Windows System Media Transport Controls (the media flyout and
// the keyboard media keys). Built as mostaqem_media.dll and called from Dart
// through FFI; the Dart bindings are generated from this header by ffigen
// (see ffigen.yaml at the project root).
//
// All functions except the callback may be called from any one thread, but
// the Dart side calls them from the UI thread. Strings are UTF-8.

#ifndef MOSTAQEM_MEDIA_H_
#define MOSTAQEM_MEDIA_H_

#include <stdbool.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#if defined(_WIN32) && defined(MOSTAQEM_MEDIA_BUILD)
#define MOSTAQEM_MEDIA_API __declspec(dllexport)
#elif defined(_WIN32)
#define MOSTAQEM_MEDIA_API __declspec(dllimport)
#else
#define MOSTAQEM_MEDIA_API
#endif

// A button or seek request from the system media controls.
typedef enum MostaqemMediaEvent {
  MOSTAQEM_MEDIA_EVENT_PLAY = 0,
  MOSTAQEM_MEDIA_EVENT_PAUSE = 1,
  MOSTAQEM_MEDIA_EVENT_NEXT = 2,
  MOSTAQEM_MEDIA_EVENT_PREVIOUS = 3,
  // |value| holds the requested position in milliseconds.
  MOSTAQEM_MEDIA_EVENT_SEEK = 4,
} MostaqemMediaEvent;

// Called on a system thread pool thread, never the UI thread. |value| is only
// meaningful for MOSTAQEM_MEDIA_EVENT_SEEK.
typedef void (*MostaqemMediaCallback)(int32_t event, int64_t value);

// Attaches the media controls to this process's Flutter window and starts
// forwarding button presses to |callback|. Returns false when the controls are
// unavailable (no Flutter window yet, or no SMTC on this system); every other
// call is then a no-op. Calling it again replaces the callback.
MOSTAQEM_MEDIA_API bool mostaqem_media_init(MostaqemMediaCallback callback);

// Sets what the flyout shows. |artwork_url| may be NULL or empty to keep the
// current artwork; it accepts http(s) and file URIs. |duration_ms| <= 0 leaves
// the timeline length unchanged.
MOSTAQEM_MEDIA_API void mostaqem_media_update_metadata(const char* title,
                                                       const char* artist,
                                                       const char* artwork_url,
                                                       int64_t duration_ms);

MOSTAQEM_MEDIA_API void mostaqem_media_update_playback_state(bool is_playing);

MOSTAQEM_MEDIA_API void mostaqem_media_update_position(int64_t position_ms,
                                                       int64_t duration_ms);

// Detaches the controls and drops the callback. After it returns the callback
// is never called again, so the caller may free it.
MOSTAQEM_MEDIA_API void mostaqem_media_dispose(void);

#ifdef __cplusplus
}  // extern "C"
#endif

#endif  // MOSTAQEM_MEDIA_H_
