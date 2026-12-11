// ignore_for_file: strict_raw_type, inference_failure_on_instance_creation

import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart';
import 'package:mostaqem/src/core/translations/translations_repository.dart';
import 'package:mostaqem/src/screens/navigation/repository/player_repository.dart';
import 'package:mostaqem/src/screens/navigation/widgets/squiggly/squiggly_slider.dart';
import 'package:mostaqem/src/screens/settings/appearance/providers/squiggly_notifier.dart';
import 'package:mostaqem/src/shared/widgets/hover_builder.dart';
import 'package:mostaqem/src/shared/widgets/tooltip_icon.dart';

class PlayControls extends ConsumerStatefulWidget {
  const PlayControls({this.scale = 2, super.key});

  final double scale;

  @override
  ConsumerState<PlayControls> createState() => _PlayControlsState();
}

class _PlayControlsState extends ConsumerState<PlayControls>
    with SingleTickerProviderStateMixin {
  late AnimationController controller;
  late Animation<double> animation;

  Icon loopIcon(PlaylistMode state, Color color) {
    if (state == PlaylistMode.none) {
      return Icon(Icons.repeat, size: 16, color: color);
    }
    if (state == PlaylistMode.single) {
      return Icon(Icons.repeat, size: 16, color: color);
    }
    return Icon(Icons.repeat_one_outlined, size: 16, color: color);
  }

  @override
  void initState() {
    super.initState();
    controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    animation = Tween<double>(begin: 0, end: 1).animate(controller);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  String displayRepeat(PlaylistMode mode) {
    switch (mode) {
      case PlaylistMode.none:
        return 'تشغيل الإعادة';
      case PlaylistMode.single:
        return 'تشيل إعادة مرة واحدة';
      case PlaylistMode.loop:
        return 'ايقاف الإعادة';
    }
  }

  @override
  Widget build(BuildContext context) {
    final player = ref.watch(playerProvider);
    final isSquiggly = ref.watch(squigglyProvider);

    if (player.isPlaying) {
      controller.reverse();
    } else {
      controller.forward();
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ToolTipIconButton(
                message: context.tr.shuffle,
                onPressed: () async {
                  await ref.read(playerProvider.notifier).shuffle();
                },
                icon: Icon(
                  Icons.shuffle,
                  color: player.isShuffle
                      ? Theme.of(context).colorScheme.onSecondaryContainer
                      : Theme.of(context).colorScheme.onSecondaryContainer
                            .withValues(alpha: 0.4),
                ),
                iconSize: 16,
              ),

              Tooltip(
                message: context.tr.previous,
                preferBelow: false,
                child: IconButton(
                  onPressed: () async {
                    await ref.read(playerProvider.notifier).playPrevious();
                  },

                  icon: Icon(
                    Icons.skip_previous_outlined,
                    color: ref.watch(playerProvider.notifier).isFirstChapter()
                        ? Theme.of(context).colorScheme.onSecondaryContainer
                              .withValues(alpha: 0.5)
                        : Theme.of(context).colorScheme.onSecondaryContainer,
                  ),
                  iconSize: 25,
                ),
              ),
              Tooltip(
                message: context.tr.play,
                preferBelow: false,
                child: IconButton(
                  color: Theme.of(context).colorScheme.onPrimary,

                  onPressed: () async {
                    await ref.read(playerProvider.notifier).handlePlayPause();
                  },
                  style: ButtonStyle(
                    backgroundColor: WidgetStatePropertyAll(
                      Theme.of(context).colorScheme.primary,
                    ),
                    shape: WidgetStatePropertyAll(
                      RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  icon: AnimatedIcon(
                    icon: AnimatedIcons.pause_play,
                    progress: animation,
                  ),

                  iconSize: 30,
                ),
              ),
              ToolTipIconButton(
                message: context.tr.next,

                onPressed: () async {
                  await ref.read(playerProvider.notifier).playNext();
                },
                icon: Icon(
                  Icons.skip_next_outlined,
                  color: ref.watch(playerProvider.notifier).isLastchapter()
                      ? Theme.of(context).colorScheme.onSecondaryContainer
                            .withValues(alpha: 0.5)
                      : Theme.of(context).colorScheme.onSecondaryContainer,
                ),
                iconSize: 25,
              ),
              ToolTipIconButton(
                message: displayRepeat(player.loop),
                onPressed: () async {
                  ref.read(playerProvider.notifier).loop();
                },
                icon: loopIcon(
                  player.loop,
                  player.loop == PlaylistMode.none
                      ? Theme.of(context).colorScheme.onSecondaryContainer
                            .withValues(alpha: 0.5)
                      : Theme.of(context).colorScheme.onSecondaryContainer,
                ),
                iconSize: 16,
              ),
            ],
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(ref.watch(playerProvider.notifier).playerTime().currentTime),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width / widget.scale,
                maxHeight: 10,
              ),
              child: Consumer(
                builder: (context, ref, child) {
                  final position = player.position.inSeconds.toDouble();
                  final duration = player.duration.inSeconds.toDouble();
                  return Stack(
                    children: [
                      Visibility(
                        visible: false,
                        child: Padding(
                          padding: const EdgeInsets.only(
                            top: 4,
                            left: 25,
                            right: 25,
                          ),
                          child: LinearProgressIndicator(
                            value: player.buffering.inSeconds.toDouble(),
                            borderRadius: BorderRadius.circular(12),
                            valueColor: AlwaysStoppedAnimation(
                              Theme.of(
                                context,
                              ).colorScheme.primary.withValues(alpha: 0.2),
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
                            child: isSquiggly
                                ? SquigglyPlayerSlider(
                                    position: position,
                                    duration: duration,
                                  )
                                : NormalPlayerSlider(
                                    position: position,
                                    duration: duration,
                                  ),
                          );
                        },
                      ),
                    ],
                  );
                },
              ),
            ),
            Text(ref.watch(playerProvider.notifier).playerTime().durationTime),
          ],
        ),
      ],
    );
  }
}

class NormalPlayerSlider extends ConsumerWidget {
  const NormalPlayerSlider({
    required this.position,
    required this.duration,
    super.key,
  });

  final double position;
  final double duration;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Slider(
      value: max(0, min(position, duration)),

      max: duration,
      onChangeStart: (_) async {
        final isPlaying = ref.read(playerProvider).isPlaying;
        if (isPlaying) {
          await ref.read(playerProvider.notifier).player.pause();
        }
      },
      onChangeEnd: (value) async {
        await ref
            .read(playerProvider.notifier)
            .handleSeek(Duration(seconds: value.toInt()));
        await ref.read(playerProvider.notifier).player.play();
      },
      onChanged: (value) {
        ref
            .read(playerProvider.notifier)
            .changePosition(Duration(seconds: value.toInt()));
      },
    );
  }
}

class SquigglyPlayerSlider extends ConsumerWidget {
  const SquigglyPlayerSlider({
    required this.position,
    required this.duration,
    super.key,
  });

  final double position;
  final double duration;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SquigglySlider(
      squiggleAmplitude: 3,
      squiggleWavelength: 5,
      squiggleSpeed: 0.2,
      useLineThumb: true,

      value: max(0, min(position, duration)),
      max: duration,
      onChangeStart: (_) async {
        final isPlaying = ref.read(playerProvider).isPlaying;
        if (isPlaying) {
          await ref.read(playerProvider.notifier).player.pause();
        }
      },
      onChangeEnd: (value) async {
        await ref
            .read(playerProvider.notifier)
            .handleSeek(Duration(seconds: value.toInt()));
        await ref.read(playerProvider.notifier).player.play();
      },
      onChanged: (value) {
        ref
            .read(playerProvider.notifier)
            .changePosition(Duration(seconds: value.toInt()));
      },
    );
  }
}
