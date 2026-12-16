import 'dart:io';

import 'package:launch_at_startup/launch_at_startup.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostaqem/src/core/posthog/posthog.dart';
import 'package:mostaqem/src/core/translations/translations_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'startup_provider.g.dart';

/// Same id and program as launch_at_startup 0.5's `setup(appName: 'Mostaqem')`,
/// so autostart entries made by older app versions are still recognised.
LaunchAtLogin? _launchAtLogin() {
  if (!LaunchAtLogin.isSupported()) return null;
  final launchAtLogin = LaunchAtLogin.createWithIdAndDisplayName(
    'Mostaqem',
    'Mostaqem',
  );
  launchAtLogin?.setProgram(Platform.resolvedExecutable, []);
  return launchAtLogin;
}

@riverpod
class StartupNotifier extends _$StartupNotifier {
  @override
  Future<String> build() async {
    final launchAtLogin = _launchAtLogin();
    final isEnabled = launchAtLogin?.isEnabled ?? false;
    launchAtLogin?.dispose();

    return isEnabled ? 'دائما' : 'ابدا';
  }

  Future<void> toggle({required String value}) async {
    final launchAtLogin = _launchAtLogin();
    if (value == 'دائما') {
      state = const AsyncData('دائما');
      launchAtLogin?.enable();
    } else {
      state = const AsyncData('ابدا');
      launchAtLogin?.disable();
    }
    captureEvent('launch_at_login_changed', {'enabled': value == 'دائما'});
    launchAtLogin?.dispose();
  }
}

String getStartupValue(BuildContext context, String value) {
  if (value == 'دائما') {
    return context.tr.always;
  }
  return context.tr.never;
}
