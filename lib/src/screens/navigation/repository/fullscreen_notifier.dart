import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mostaqem/src/core/posthog/posthog.dart';
import 'package:mostaqem/src/core/window/app_window.dart';

final isFullScreenProvider = NotifierProvider<FullScreenNotifier, bool>(
  FullScreenNotifier.new,
);

class FullScreenNotifier extends Notifier<bool> {
  @override
  bool build() {
    return false;
  }

  void toggle({required bool value}) {
    state = value;
    appWindow?.isFullScreen = value;
    captureEvent('fullscreen_toggled', {'on': value});
  }
}
