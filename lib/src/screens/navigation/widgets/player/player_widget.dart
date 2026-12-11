import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostaqem/src/core/discord/discord_provider.dart';
import 'package:mostaqem/src/core/window/app_window.dart';
import 'package:mostaqem/src/screens/fullscreen/widgets/full_screen_player_controls.dart';
import 'package:mostaqem/src/screens/navigation/repository/fullscreen_notifier.dart';
import 'package:mostaqem/src/screens/navigation/widgets/player/broadcast/broadcast_player.dart';
import 'package:mostaqem/src/screens/navigation/widgets/player/broadcast/fullscreen_controls.dart';
import 'package:mostaqem/src/screens/navigation/widgets/player/normal_player.dart';
import 'package:mostaqem/src/screens/navigation/widgets/providers/playing_provider.dart';
import 'package:window_manager/window_manager.dart'
    show Window, WindowCloseRequestedEvent;

final isCollapsedProvider = StateProvider<bool>((ref) => false);

class PlayerWidget extends ConsumerStatefulWidget {
  const PlayerWidget({super.key});

  @override
  ConsumerState<PlayerWidget> createState() => _PlayerWidgetState();
}

class _PlayerWidgetState extends ConsumerState<PlayerWidget> {
  final Window? _window = appWindow;
  int? _closeListener;

  @override
  void initState() {
    super.initState();
    _closeListener = _window?.addListener((event) {
      if (event is WindowCloseRequestedEvent) {
        ref.read(clearRPCDiscordProvider);
      }
    });
  }

  @override
  void dispose() {
    if (_closeListener case final id?) _window?.removeListener(id);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isFullScreen = ref.watch(isFullScreenProvider);
    final isBroadcast = ref.watch(isBroadcastProvider);
    return Stack(
      children: [
        Container(
          height: 100,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(12),
              topRight: Radius.circular(12),
            ),
            color: isFullScreen
                ? Colors.transparent
                : Theme.of(context).colorScheme.surface,
          ),
          child: isFullScreen
              ? isBroadcast
                    ? const BroadcastFullscreenControls()
                    : const FullScreenPlayControls()
              : LayoutBuilder(
                  builder: (context, constraints) {
                    return constraints.minWidth < 1285 && !isBroadcast
                        ? FittedBox(
                            child: NormalPlayer(isFullScreen: isFullScreen),
                          )
                        : isBroadcast
                        ? BroadcastPlayer(isFullScreen: isFullScreen)
                        : NormalPlayer(isFullScreen: isFullScreen);
                  },
                ),
        ),
        Visibility(
          visible: ref.watch(currentAlbumProvider) == null,
          child: MouseRegion(
            cursor: SystemMouseCursors.forbidden,
            child: Container(
              width: double.infinity,
              height: 100,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
                color: Theme.of(
                  context,
                ).colorScheme.secondaryContainer.withValues(alpha: 0.4),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
