import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostaqem/src/core/posthog/posthog.dart';
import 'package:mostaqem/src/core/routes/routes.dart';
import 'package:mostaqem/src/core/translations/translations_repository.dart';
import 'package:mostaqem/src/screens/navigation/repository/fullscreen_notifier.dart';
import 'package:mostaqem/src/screens/navigation/repository/player_repository.dart';
import 'package:mostaqem/src/shared/widgets/app_menu_bar.dart';
import 'package:mostaqem/src/shared/widgets/shortcuts/shortcuts_enum.dart';
import 'package:mostaqem/src/shared/widgets/shortcuts/shortcuts_label.dart';

class AppShortcuts extends ConsumerWidget {
  const new({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shortcuts = CallbackShortcuts(
      bindings: shortcutsBindings(context, ref),
      child: child,
    );
    if (!Platform.isMacOS) return shortcuts;

    BuildContext dialogContext() =>
        ref.read(goRouterProvider).routerDelegate.navigatorKey.currentContext ??
        context;
    // Replaces the whole native menu, so the standard items are listed too.
    return PlatformMenuBar(
      menus: [
        PlatformMenu(
          label: 'Mostaqem',
          menus: [
            const PlatformMenuItemGroup(
              members: [PlatformProvidedMenuItem(type: .about)],
            ),
            PlatformMenuItemGroup(
              members: [
                PlatformMenuItem(
                  label: 'Settings…',
                  shortcut: const SingleActivator(
                    LogicalKeyboardKey.comma,
                    meta: true,
                  ),
                  onSelected: () =>
                      ref.read(goRouterProvider).push('/settings'),
                ),
              ],
            ),
            const PlatformMenuItemGroup(
              members: [PlatformProvidedMenuItem(type: .servicesSubmenu)],
            ),
            const PlatformMenuItemGroup(
              members: [
                PlatformProvidedMenuItem(type: .hide),
                PlatformProvidedMenuItem(type: .hideOtherApplications),
                PlatformProvidedMenuItem(type: .showAllApplications),
              ],
            ),
            const PlatformMenuItemGroup(
              members: [PlatformProvidedMenuItem(type: .quit)],
            ),
          ],
        ),
        const PlatformMenu(
          label: 'Window',
          menus: [
            PlatformProvidedMenuItem(type: .minimizeWindow),
            PlatformProvidedMenuItem(type: .zoomWindow),
            PlatformProvidedMenuItem(type: .toggleFullScreen),
          ],
        ),
        PlatformMenu(
          label: 'Help',
          menus: [
            PlatformMenuItem(
              label: 'Keyboard Shortcuts',
              shortcut: const SingleActivator(LogicalKeyboardKey.f1),
              onSelected: () {
                captureEvent('shortcuts_help_opened', {'source': 'menu'});
                showDialog<Dialog>(
                  context: dialogContext(),
                  builder: helpShortcuts,
                );
              },
            ),
          ],
        ),
      ],
      child: shortcuts,
    );
  }
}

Dialog helpShortcuts(BuildContext context) {
  return Dialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 300, vertical: 100),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    child: SizedBox(
      height: ShortcutsEnum.values.length * 100,
      width: 500,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Scrollbar(
          thumbVisibility: true,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Align(alignment: Alignment.topLeft, child: CloseButton()),
                Text(
                  context.tr.shortcuts,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 50),
                  child: Divider(),
                ),
                const SizedBox(height: 5),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: ShortcutsEnum.values
                      .map((e) => ShortcutLabel(shortcut: e))
                      .toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

Map<ShortcutActivator, VoidCallback> shortcutsBindings(
  BuildContext context,
  WidgetRef ref,
) {
  final bindings = <ShortcutActivator, VoidCallback>{};
  // AppShortcuts sits above the router's Navigator, so dialogs it opens
  // need a context from inside that Navigator.
  BuildContext dialogContext() =>
      ref.read(goRouterProvider).routerDelegate.navigatorKey.currentContext ??
      context;

  for (final shortcut in ShortcutsEnum.values) {
    // One instance per shortcut: activators don't compare equal, so a second
    // `shortcut.activator` call would not find this entry in the map.
    final activator = shortcut.activator;
    switch (shortcut) {
      case ShortcutsEnum.playPause:
        bindings[activator] = () =>
            unawaited(ref.read(playerProvider.notifier).handlePlayPause());

      case ShortcutsEnum.mute:
        bindings[activator] = () {
          final volume = ref.read(playerProvider).volume;
          if (volume > 0) {
            unawaited(ref.read(playerProvider.notifier).handleVolume(0));
          } else {
            unawaited(ref.read(playerProvider.notifier).handleVolume(1));
          }
        };
      case ShortcutsEnum.settings:
        bindings[activator] = () =>
            ref.read(goRouterProvider).push('/settings');
      case ShortcutsEnum.checkUpdate:
        bindings[activator] = () => checkUpdateDialog(dialogContext(), ref);
      case ShortcutsEnum.exitFullscreen:
        bindings[activator] = () {
          if (ref.read(isFullScreenProvider)) {
            ref.read(isFullScreenProvider.notifier).toggle(value: false);
          }
        };
      case ShortcutsEnum.quit:
        bindings[activator] = () => exit(0);
      case ShortcutsEnum.help:
        bindings[activator] = () {
          captureEvent('shortcuts_help_opened', {'source': 'f1'});
          showDialog<Dialog>(context: dialogContext(), builder: helpShortcuts);
        };
      case ShortcutsEnum.playNext:
        bindings[activator] = () =>
            unawaited(ref.read(playerProvider.notifier).playNext());
      case ShortcutsEnum.playPrevious:
        bindings[activator] = () =>
            unawaited(ref.read(playerProvider.notifier).playPrevious());
      case ShortcutsEnum.repeat:
        bindings[activator] = () => ref.read(playerProvider.notifier).loop();
      case ShortcutsEnum.enterFullscreen:
        bindings[activator] = () {
          if (!ref.read(isFullScreenProvider)) {
            ref.read(isFullScreenProvider.notifier).toggle(value: true);
          }
        };
    }
    // Counts every key press, to see which shortcuts people know about.
    final callback = bindings[activator]!;
    bindings[activator] = () {
      captureEvent('shortcut_used', {'shortcut': shortcut.name});
      callback();
    };
  }

  return bindings;
}
