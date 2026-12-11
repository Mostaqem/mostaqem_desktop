import 'package:window_manager/window_manager.dart' as wm;

/// The app's only window. `getCurrent()` answers the active window, which on
/// Windows a window not shown yet at startup is not, so fall back to the
/// process's single window.
wm.Window? get appWindow =>
    wm.WindowManager.instance.getCurrent() ??
    wm.WindowManager.instance.getAll().firstOrNull;
