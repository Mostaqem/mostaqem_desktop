#define MOSTAQEM_WINDOW_BUILD
#include "mostaqem_window.h"

#include <windows.h>
#include <dwmapi.h>

#include "flutter_window_lookup.h"

namespace {

// Windows 11 window attribute, spelled out for SDKs older than 10.0.22000.
constexpr DWORD kCaptionColor = 35;  // DWMWA_CAPTION_COLOR

}  // namespace

extern "C" {

bool mostaqem_window_set_caption_color(uint32_t argb) {
  HWND window = mostaqem::FindFlutterWindow();
  if (!window) return false;

  const COLORREF color = RGB((argb >> 16) & 0xFF, (argb >> 8) & 0xFF,
                             argb & 0xFF);
  // Only the title bar background: the window border stays native.
  return SUCCEEDED(DwmSetWindowAttribute(window, kCaptionColor, &color,
                                         sizeof(color)));
}

}  // extern "C"
