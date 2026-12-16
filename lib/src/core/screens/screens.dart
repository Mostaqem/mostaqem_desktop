import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostaqem/src/core/routes/routes.dart';
import 'package:mostaqem/src/core/translations/translations_repository.dart';
import 'package:mostaqem/src/screens/home/home_screen.dart';
import 'package:mostaqem/src/screens/occasions/domain/occasions_repository.dart';
import 'package:mostaqem/src/screens/occasions/occasions.dart';
import 'package:mostaqem/src/screens/offline/offline.dart';
import 'package:mostaqem/src/screens/settings/settings_screen.dart';

class Screen {
  new({
    required this.icon,
    required this.label,
    required this.widget,
    required this.selectedIcon,
  });
  Icon icon;
  Icon selectedIcon;
  String label;
  Widget widget;
}

/// The navigation rail's tabs, in order. Settings is always last;
/// [withOccasions] adds the occasions tab before it on special days.
Set<Screen> getChildrenScreens(
  BuildContext context, {
  required bool withOccasions,
}) {
  return {
    Screen(
      icon: const Icon(Icons.home_outlined),
      label: context.tr.home,
      selectedIcon: const Icon(Icons.home),
      widget: const HomeScreen(),
    ),
    // Screen(
    //   icon: const Icon(Icons.favorite_border_outlined),
    //   selectedIcon: const Icon(Icons.favorite),
    //   label: 'Favorites',
    //   widget: const FavoritesScreen(),
    // ),
    Screen(
      icon: const Icon(Icons.folder_outlined),
      selectedIcon: const Icon(Icons.folder),
      label: context.tr.downloads,
      widget: const DownloadsScreen(),
    ),
    if (withOccasions)
      Screen(
        icon: const Icon(Icons.star_outline_rounded),
        selectedIcon: const Icon(Icons.star_rounded),
        label: context.tr.occasions,
        widget: const OccasionsScreen(),
      ),
    Screen(
      icon: const Icon(Icons.settings_outlined),
      selectedIcon: const Icon(Icons.settings),
      label: context.tr.settings,
      widget: const SettingsScreen(),
    ),
  };
}

/// Index of the settings tab in [getChildrenScreens].
int settingsTabIndex({required bool withOccasions}) => withOccasions ? 3 : 2;

/// Shows the settings tab, first closing any page opened over the main
/// window (queue, reciters...).
void openSettings(WidgetRef ref) {
  final withOccasions = ref.read(occasionsRepoProvider).isTodaySpecial();
  ref.read(indexScreenProvider.notifier).state = settingsTabIndex(
    withOccasions: withOccasions,
  );
  ref.read(goRouterProvider).go('/');
}

final childrenProvider = StateProvider<Set<Screen>>((ref) => const {});

final indexScreenProvider = StateProvider<int>((ref) => 0);
