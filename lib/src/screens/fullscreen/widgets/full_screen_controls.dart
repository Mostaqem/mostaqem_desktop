import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostaqem/src/core/routes/routes.dart';
import 'package:mostaqem/src/core/translations/translations_repository.dart';
import 'package:mostaqem/src/screens/navigation/repository/fullscreen_notifier.dart';
import 'package:mostaqem/src/screens/navigation/widgets/player/download_manager.dart';
import 'package:mostaqem/src/screens/navigation/widgets/player/recitation_widget.dart';
import 'package:mostaqem/src/shared/widgets/tooltip_icon.dart';

class FullScreenControl extends ConsumerWidget {
  const FullScreenControl({required this.isFullScreen, super.key});

  final bool isFullScreen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ToolTipIconButton(
      onPressed: () {
        final fullScreen = ref.read(isFullScreenProvider.notifier);
        if (ref.read(isFullScreenProvider)) {
          fullScreen.toggle(value: false);
          return;
        }
        ref.read(recitationHeight.notifier).state = 0;
        ref.read(downloadHeightProvider.notifier).state = 0;
        ref.read(goRouterProvider).go('/');
        fullScreen.toggle(value: true);
      },
      icon: Icon(
        isFullScreen
            ? Icons.close_fullscreen_outlined
            : Icons.open_in_full_outlined,
        size: 16,
        color: isFullScreen
            ? Colors.white
            : Theme.of(context).colorScheme.onSecondaryContainer,
      ),
      message: isFullScreen
          ? context.tr.minimize_screen
          : context.tr.maximize_screen,
    );
  }
}
