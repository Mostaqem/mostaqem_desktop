import 'dart:ffi';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:mostaqem/src/core/window/mostaqem_window_bindings.g.dart';

/// Paints the Windows title bar in the app's background color, following
/// theme changes. Does nothing on other platforms, and on Windows 10, which
/// keeps its own title bar color.
class WindowsTitleBarColor extends StatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  State<WindowsTitleBarColor> createState() => _WindowsTitleBarColorState();
}

class _WindowsTitleBarColorState extends State<WindowsTitleBarColor> {
  int? _applied;

  @override
  Widget build(BuildContext context) {
    if (Platform.isWindows) {
      final argb = Theme.of(context).scaffoldBackgroundColor.toARGB32();
      if (argb != _applied) {
        _applied = argb;
        // After the frame, so the title bar changes with the new colors.
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _setCaptionColor(argb),
        );
      }
    }
    return widget.child;
  }
}

/// The title bar API in `mostaqem_media.dll`, built from `native/`. Null
/// when the DLL is missing, so the title bar just keeps its default color.
final MostaqemWindowBindings? _bindings = () {
  try {
    return MostaqemWindowBindings(DynamicLibrary.open('mostaqem_media.dll'));
    // DynamicLibrary.open reports a missing or broken DLL this way.
    // ignore: avoid_catching_errors
  } on ArgumentError catch (e) {
    debugPrint('Title bar color unavailable: $e');
    return null;
  }
}();

void _setCaptionColor(int argb) {
  _bindings?.mostaqem_window_set_caption_color(argb);
}
