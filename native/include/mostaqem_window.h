// C API for the app window's title bar on Windows. Built into
// mostaqem_media.dll and called from Dart through FFI; the Dart bindings are
// generated from this header by tool/ffigen.dart.

#ifndef MOSTAQEM_WINDOW_H_
#define MOSTAQEM_WINDOW_H_

#include <stdbool.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#if defined(_WIN32) && defined(MOSTAQEM_WINDOW_BUILD)
#define MOSTAQEM_WINDOW_API __declspec(dllexport)
#elif defined(_WIN32)
#define MOSTAQEM_WINDOW_API __declspec(dllimport)
#else
#define MOSTAQEM_WINDOW_API
#endif

// Paints the title bar background |argb| (0xAARRGGBB, as Flutter's
// Color.toARGB32 gives it; alpha is ignored). Returns false when there is no
// Flutter window yet or Windows cannot color the title bar: that needs
// Windows 11, and Windows 10 keeps its own color. The window border is left
// to Windows.
MOSTAQEM_WINDOW_API bool mostaqem_window_set_caption_color(uint32_t argb);

#ifdef __cplusplus
}  // extern "C"
#endif

#endif  // MOSTAQEM_WINDOW_H_
