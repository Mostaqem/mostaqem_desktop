import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostaqem/src/core/translations/translations_repository.dart';
import 'package:mostaqem/src/screens/navigation/repository/fullscreen_notifier.dart';
import 'package:mostaqem/src/screens/navigation/repository/player_repository.dart';
import 'package:mostaqem/src/shared/widgets/hover_builder.dart';

class VolumeControls extends ConsumerWidget {
  const VolumeControls({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(playerProvider);
    final isFullScreen = ref.watch(isFullScreenProvider);
    final locale = ref.watch(localeProvider).languageCode;
    return Row(
      children: [
        Tooltip(
          message: player.volume > 0 ? 'صامت' : 'تشغيل',
          preferBelow: false,
          child: RotatedBox(
            quarterTurns: locale == 'ar' ? 2 : 0,
            child: IconButton(
              onPressed: () {
                if (player.volume > 0) {
                  unawaited(ref.read(playerProvider.notifier).handleVolume(0));
                } else {
                  unawaited(ref.read(playerProvider.notifier).handleVolume(1));
                }
              },
              icon: player.volume == 0
                  ? Icon(
                      Icons.volume_mute_outlined,
                      size: 16,
                      color: isFullScreen
                          ? Colors.white
                          : Theme.of(context).colorScheme.onSecondaryContainer,
                    )
                  : Icon(
                      Icons.volume_up_outlined,
                      size: 16,
                      color: isFullScreen
                          ? Colors.white
                          : Theme.of(context).colorScheme.onSecondaryContainer,
                    ),
            ),
          ),
        ),
        HoverBuilder(
          builder: (isHovered) {
            return SliderTheme(
              data: SliderThemeData(
                thumbShape: RoundSliderThumbShape(
                  enabledThumbRadius: isHovered ? 7 : 3,
                  elevation: 0,
                ),
              ),
              child: SizedBox(
                width: 140,
                child: Slider(
                  key: const Key('volume'),
                  activeColor: isFullScreen ? Colors.white : null,
                  value: ref.watch(playerProvider).volume,
                  onChanged: (v) =>
                      ref.read(playerProvider.notifier).handleVolume(v),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
