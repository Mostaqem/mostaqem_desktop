import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

const _channel = MethodChannel('app_window');

/// Native fullscreen, implemented in each platform runner.
Future<void> setFullScreen({required bool value}) =>
    _channel.invokeMethod('setFullScreen', value);

/// Height of the transparent macOS title bar the content runs under.
const macTitleBarHeight = 28.0;

/// Empty strip under the macOS traffic lights that moves the window like a
/// native title bar.
class MacTitleBar extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Platform.isMacOS) return const SizedBox.shrink();
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: (_) => _channel.invokeMethod<void>('startDrag'),
      onDoubleTap: () => _channel.invokeMethod<void>('titleBarDoubleClick'),
      child: const SizedBox(height: macTitleBarHeight, width: double.infinity),
    );
  }
}
