import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:mostaqem/src/core/env/env.dart';
import 'package:posthog_flutter/posthog_flutter.dart';

/// Captures [event] without ever failing or stalling the caller.
///
/// Does nothing when PostHog was not set up (for example, no token).
void captureEvent(String event, [Map<String, Object>? properties]) {
  try {
    unawaited(
      Posthog()
          .capture(eventName: event, properties: properties)
          .catchError((Object _) {}),
    );
  } on Object catch (error) {
    debugPrint('PostHog capture failed: $error');
  }
}

/// Records a screen view for screens that are not routes, without ever
/// failing or stalling the caller.
void captureScreen(String name) {
  try {
    unawaited(Posthog().screen(screenName: name).catchError((Object _) {}));
  } on Object catch (error) {
    debugPrint('PostHog screen failed: $error');
  }
}

/// Sends a purpose-written log line to PostHog Logs without ever failing or
/// stalling the caller.
///
/// Only lines emitted through these helpers are exported; the app's existing
/// `dart:developer` logs are not. Do not pass secrets, request bodies or user
/// data in [attributes].
void logInfo(String body, [Map<String, Object>? attributes]) {
  try {
    unawaited(Posthog().logger.info(body, attributes));
  } on Object catch (error) {
    debugPrint('PostHog log failed: $error');
  }
}

/// Like [logInfo], at error severity.
void logError(String body, [Map<String, Object>? attributes]) {
  try {
    unawaited(Posthog().logger.error(body, attributes));
  } on Object catch (error) {
    debugPrint('PostHog log failed: $error');
  }
}

/// Sets up the PostHog Flutter SDK once, before `runApp`.
///
/// The token and host come from `--dart-define-from-file .env`
/// (`POSTHOG_PROJECT_TOKEN`, `POSTHOG_HOST`). When the token is missing the
/// SDK is left uninitialized and the app keeps working. Call sites reach the
/// client with `Posthog()`.
///
/// @see https://posthog.com/docs/libraries/flutter
Future<void> setupPostHog() async {
  final token = Constants.posthogProjectToken.trim();
  if (token.isEmpty) {
    if (kDebugMode) {
      developer.log(
        'POSTHOG_PROJECT_TOKEN variable required by PostHog is missing or '
        'un-configured, this causes events to be silently missed. This error '
        'stops appearing once POSTHOG_PROJECT_TOKEN is configured',
        name: 'PostHog',
        level: 1000,
      );
    }
    return;
  }

  try {
    final config = PostHogConfig(token);
    final host = Constants.posthogHost.trim();
    if (host.isNotEmpty) {
      config.host = host;
    }
    config.debug = kDebugMode;
    config.errorTrackingConfig.captureFlutterErrors = true;
    config.errorTrackingConfig.capturePlatformDispatcherErrors = true;
    config.errorTrackingConfig.inAppIncludes.add('package:mostaqem');
    config.logsConfig.serviceName = 'mostaqem-desktop';
    config.logsConfig.environment = kDebugMode ? 'development' : 'production';
    await Posthog().setup(config);
    // Desktop and iOS share one PostHog project; filter insights on `app`.
    await Posthog().register('app', 'desktop');
    await Posthog().register('install_channel', installChannel());
    captureEvent('app_opened');
    logInfo('app started', {'platform': defaultTargetPlatform.name});
  } on Object catch (error) {
    // Analytics must never stop the app from starting.
    debugPrint('PostHog setup failed: $error');
  }
}

/// Where this copy of the app was installed from, read from the running
/// executable's location and environment.
///
/// The formats we ship, and the value each one reports:
/// - Windows: `microsoft_store`, `installer` (Inno setup or Winget), `zip`
/// - Linux: `appimage`, `tarball`, `deb`, `rpm`, `aur` (Arch users)
/// - macOS: `dmg` (run from /Applications)
/// Anything else reports `other`.
///
/// shortcut: Winget installs the same Inno installer as the direct download,
/// so both report `installer`; pass a build flag if they must be split.
@visibleForTesting
String installChannel({
  String? os,
  String? executable,
  Map<String, String>? environment,
  bool Function(String path)? exists,
}) {
  os ??= Platform.operatingSystem;
  executable ??= Platform.resolvedExecutable;
  environment ??= Platform.environment;
  exists ??= (path) =>
      FileSystemEntity.typeSync(path) != FileSystemEntityType.notFound;

  switch (os) {
    case 'windows':
      if (Constants.mStore || executable.contains(r'\WindowsApps\')) {
        return 'microsoft_store';
      }
      // By string, not File.parent: tests run this on non-Windows hosts.
      final cut = executable.lastIndexOf(r'\');
      final dir = cut < 0 ? '.' : executable.substring(0, cut);
      return exists('$dir\\unins000.exe') ? 'installer' : 'zip';
    case 'linux':
      if (environment.containsKey('APPIMAGE')) return 'appimage';
      final systemWide =
          executable.startsWith('/usr/') || executable.startsWith('/opt/');
      if (!systemWide) return 'tarball';
      if (exists('/var/lib/pacman/local')) return 'aur';
      if (exists('/var/lib/dpkg/info/mostaqem.list')) return 'deb';
      return 'rpm';
    case 'macos':
      return executable.startsWith('/Applications/') ? 'dmg' : 'other';
  }
  return 'other';
}
