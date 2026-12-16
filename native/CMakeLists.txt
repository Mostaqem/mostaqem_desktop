# mostaqem_media: Windows System Media Transport Controls and title bar color
# behind a C API, loaded from Dart with FFI (lib/src/core/windows_media/ and
# lib/src/core/window/).
#
# Included from windows/CMakeLists.txt, which installs the DLL next to the
# runner executable.
cmake_minimum_required(VERSION 3.14)
project(mostaqem_media LANGUAGES CXX)

add_library(mostaqem_media SHARED
  "src/flutter_window_lookup.cpp"
  "src/mostaqem_media.cpp"
  "src/mostaqem_window.cpp"
)

# C++20: newer MSVC rejects the <experimental/coroutine> header C++/WinRT
# falls back to under C++17. /EHsc because it reports failures as exceptions.
target_compile_features(mostaqem_media PRIVATE cxx_std_20)
target_compile_options(mostaqem_media PRIVATE /W4 /WX /EHsc /permissive-)
target_compile_definitions(mostaqem_media PRIVATE
  UNICODE _UNICODE NOMINMAX WIN32_LEAN_AND_MEAN)
target_include_directories(mostaqem_media PUBLIC
  "${CMAKE_CURRENT_SOURCE_DIR}/include")
target_link_libraries(mostaqem_media PRIVATE "windowsapp.lib" "dwmapi.lib")
