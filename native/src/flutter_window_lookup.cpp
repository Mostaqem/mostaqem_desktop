#include "flutter_window_lookup.h"

#include <cwchar>
#include <iterator>

namespace mostaqem {
namespace {

// The class name Flutter's Windows runner registers for its top-level window.
constexpr wchar_t kFlutterWindowClass[] = L"FLUTTER_RUNNER_WIN32_WINDOW";

}  // namespace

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

}  // namespace mostaqem
