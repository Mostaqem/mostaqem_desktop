import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostaqem/src/core/translations/translations_repository.dart';
import 'package:mostaqem/src/screens/navigation/repository/player_repository.dart';
import 'package:mostaqem/src/screens/reading/reading_screen.dart';
import 'package:mostaqem/src/shared/widgets/tooltip_icon.dart';

class QueueWidget extends ConsumerWidget {
  const QueueWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(playerProvider).queue;
    final playingSurah = ref.watch(playerProvider).queueIndex;
    return Expanded(
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Theme.of(context).colorScheme.surfaceContainer,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr.next_to_play,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSecondaryContainer,
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ReorderableListView.builder(
                    itemCount: queue.length,
                    buildDefaultDragHandles: false,
                    scrollCacheExtent: const ScrollCacheExtent.pixels(100),
                    header: const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                    ),
                    onReorderItem: (oldIndex, newIndex) async {
                      await ref
                          .read(playerProvider.notifier)
                          .moveItem(oldIndex, newIndex);
                    },

                    itemBuilder: (context, index) {
                      final isSurahPlaying = index == playingSurah;
                      return ListTile(
                        key: ValueKey('$index-${queue[index].hashCode}'),
                        onTap: () {
                          unawaited(
                            ref.read(playerProvider.notifier).playItem(index),
                          );
                        },
                        leading: Row(
                          spacing: 10,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Tooltip(
                              message: context.tr.move_item,
                              child: MouseRegion(
                                cursor: SystemMouseCursors.grab,
                                child: ReorderableDragStartListener(
                                  index: index,
                                  child: Icon(
                                    Icons.drag_handle,
                                    color: isSurahPlaying
                                        ? Theme.of(context).colorScheme.primary
                                        : null,
                                  ),
                                ),
                              ),
                            ),
                            Stack(
                              children: [
                                CircleAvatar(
                                  radius: 13,
                                  child: Text(
                                    (index + 1).toString().toArabicNumbers,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        contentPadding: EdgeInsets.zero,
                        selected: isSurahPlaying,
                        title: Text(
                          queue[index].surah.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(queue[index].reciter.name),
                        trailing: ToolTipIconButton(
                          message: context.tr.remove_from_queue,
                          onPressed: () {
                            unawaited(
                              ref
                                  .read(playerProvider.notifier)
                                  .removeItem(index),
                            );
                          },
                          icon: Icon(
                            Icons.delete,
                            color: isSurahPlaying
                                ? Theme.of(context).colorScheme.primary
                                : null,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
