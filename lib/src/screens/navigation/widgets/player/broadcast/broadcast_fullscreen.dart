import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostaqem/src/core/dio/dio_helper.dart';
import 'package:mostaqem/src/screens/fullscreen/widgets/random_background.dart';
import 'package:mostaqem/src/screens/navigation/widgets/providers/playing_provider.dart';
import 'package:mostaqem/src/shared/internet_checker/network_checker.dart'
    show getConnectionProvider;

class BroadcastFullscreenWidget extends ConsumerStatefulWidget {
  const BroadcastFullscreenWidget({super.key});

  @override
  ConsumerState<BroadcastFullscreenWidget> createState() =>
      _BroadcastFullscreenWidgetState();
}

class _BroadcastFullscreenWidgetState
    extends ConsumerState<BroadcastFullscreenWidget> {
  late final ScrollController scrollController;

  @override
  void initState() {
    scrollController = ScrollController();
    super.initState();
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final connection = ref.watch(getConnectionProvider).value;
    final theme = Theme.of(context);
    final broadcast = ref.watch(currentBroadcastProvider);
    return Stack(
      children: [
        if (connection == InternetConnectionStatus.connected && isProduction)
          const RandomBackground()
        else
          SizedBox.expand(
            child: Image.asset('assets/img/kaaba.jpg', fit: BoxFit.cover),
          ),
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.transparent,
                Colors.transparent,
                Colors.transparent,
                Colors.black,
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0, 0.5, 0.3, 1],
            ),
          ),
        ),

        Padding(
          padding: const EdgeInsets.only(bottom: 220, right: 50),
          child: Align(
            alignment: Alignment.bottomRight,
            child: Text(
              broadcast.toString(),
              style: const TextStyle(fontSize: 30, color: Colors.white),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Align(
            alignment: Alignment.centerLeft,
            child: CircleAvatar(
              backgroundColor: theme.colorScheme.surface,
              child: const NextImageButton(message: 'تغير الصورة'),
            ),
          ),
        ),
      ],
    );
  }
}
