import 'dart:io';

import 'package:flutter_single_instance/flutter_single_instance.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:metadata_god/metadata_god.dart';
import 'package:mostaqem/src/app.dart';
import 'package:mostaqem/src/core/discord/discord_provider.dart';
import 'package:mostaqem/src/core/posthog/posthog.dart';
import 'package:mostaqem/src/core/window/app_window.dart';
import 'package:mostaqem/src/shared/cache/cache_helper.dart';
import 'package:mostaqem/src/shared/http_override/http_override.dart';
import 'package:smtc_windows/smtc_windows.dart';
import 'package:window_manager/window_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await CacheHelper.init();
  await setupPostHog();

  if (await FlutterSingleInstance().isFirstInstance()) {
    HttpOverrides.global = MyHttpOverrides();

    await DiscordRepository.initializeDiscord();

    MediaKit.ensureInitialized();
    await MetadataGod.initialize();

    // Initialize SMTC for Windows media controls
    if (Platform.isWindows) {
      await SMTCWindows.initialize();
    }

    appWindow
      ?..title = 'Mostaqem'
      ..minimumSize = const Size(1024, 600).toNative()
      ..backgroundColor = Colors.transparent.toNative()
      ..titleBarStyle = .hidden
      ..center()
      ..show()
      ..focus();
    runApp(const Mostaqem());
  } else {
    final err = await FlutterSingleInstance().focus();
    if (err != null) {
      debugPrint('Error: $err');
    }
  }
}
