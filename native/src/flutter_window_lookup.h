#ifndef MOSTAQEM_NATIVE_FLUTTER_WINDOW_LOOKUP_H_
#define MOSTAQEM_NATIVE_FLUTTER_WINDOW_LOOKUP_H_

#include <windows.h>

namespace mostaqem {

// The Flutter runner's top-level window in this process, or nullptr before it
// exists.
HWND FindFlutterWindow();

}  // namespace mostaqem

#endif  // MOSTAQEM_NATIVE_FLUTTER_WINDOW_LOOKUP_H_
