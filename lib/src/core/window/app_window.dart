import 'package:flutter/services.dart';

const _channel = MethodChannel('app_window');

/// Native fullscreen, implemented in each platform runner.
Future<void> setFullScreen({required bool value}) =>
    _channel.invokeMethod('setFullScreen', value);
