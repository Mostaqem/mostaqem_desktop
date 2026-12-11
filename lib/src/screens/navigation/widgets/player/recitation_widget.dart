import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostaqem/src/screens/navigation/repository/player_repository.dart';
import 'package:mostaqem/src/screens/navigation/widgets/providers/playing_provider.dart';

final Provider<int?> recitationProvider = Provider((ref) {
  return ref.watch(currentAlbumProvider)?.recitationID;
});
final recitationHeight = StateProvider<double>((ref) => 0);

class RecitationWidget extends StatelessWidget {
  const RecitationWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 105,
      right: 80,
      child: Consumer(
        builder: (context, ref, child) {
          final album = ref.watch(currentAlbumProvider);
          final recitations = album?.reciter.moshaf ?? [];
          final height =
              recitations.length.toDouble() * ref.watch(recitationHeight);
          return TapRegion(
            // Shared with the toggle button, so clicking it is not "outside".
            groupId: RecitationWidget,
            onTapOutside: height > 0
                ? (_) => ref.read(recitationHeight.notifier).state = 0
                : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.all(8),
              width: 400,
              height: height,
              child: Material(
                type: MaterialType.transparency,
                child: ListView.builder(
                  itemCount: recitations.length,
                  itemBuilder: (context, index) {
                    return RadioGroup<int>(
                      groupValue: ref.watch(recitationProvider),
                      onChanged: (_) {
                        unawaited(
                          ref
                              .read(playerProvider.notifier)
                              .play(
                                surahID: album?.surah.id ?? 1,
                                recitationID: recitations[index].id,
                              ),
                        );
                      },
                      child: RadioListTile<int>(
                        title: Text(recitations[index].name),
                        value: recitations[index].id,
                      ),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
