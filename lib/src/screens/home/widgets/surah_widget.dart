import 'dart:async';

import 'package:context_menus/context_menus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostaqem/src/core/translations/translations_repository.dart';
import 'package:mostaqem/src/screens/home/providers/home_providers.dart';
import 'package:mostaqem/src/screens/navigation/repository/download_repository.dart';
import 'package:mostaqem/src/screens/navigation/repository/player_repository.dart';
import 'package:mostaqem/src/screens/navigation/widgets/player/download_manager.dart';
import 'package:mostaqem/src/screens/navigation/widgets/providers/playing_provider.dart';
import 'package:mostaqem/src/screens/offline/repository/offline_repository.dart';
import 'package:mostaqem/src/screens/reciters/data/reciters_data.dart';
import 'package:mostaqem/src/shared/widgets/hover_builder.dart';
import 'package:mostaqem/src/shared/widgets/tooltip_icon.dart';
import 'package:vector_graphics/vector_graphics.dart';

final reciterProvider = StateProvider<Reciter?>((ref) {
  return null;
});

class SurahWidget extends ConsumerWidget {
  const SurahWidget({super.key});
  static const pageSize = 30;

  Color getCardColor({
    required DownloadState? downloadState,
    required int? downloadingSurahID,
    required int surahID,
    required int index,
    required bool isHovered,
    required BuildContext context,
  }) {
    final colors = Theme.of(context).colorScheme;
    // Highlight the surah being downloaded, not the one that is playing.
    if (downloadState == DownloadState.downloading &&
        downloadingSurahID == index + 1) {
      return colors.tertiaryContainer;
    }
    if (isSurahPlaying(index: index, surahID: surahID) || isHovered) {
      return colors.primary;
    }
    return colors.primaryContainer;
  }

  Color getCardForeground({
    required bool isHovered,
    required BuildContext context,
    required int surahID,
    required int index,
  }) {
    if (isHovered || isSurahPlaying(index: index, surahID: surahID)) {
      return Theme.of(context).colorScheme.onPrimary.withValues(alpha: 0.5);
    }
    return Theme.of(context).colorScheme.onPrimaryContainer
        .withValues(alpha: 0.5);
  }

  bool isSurahPlaying({required int surahID, required int index}) =>
      surahID - 1 == index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final surahID = ref.watch(currentSurahProvider)?.id ?? 0;
    final downlaodState = ref.watch(downloadAudioProvider)?.downloadState;
    final downloadingSurahID = ref.watch(downloadSurahProvider)?.id;
    final surahs = ref.watch(fetchAllChaptersProvider);
    final downloaded = ref.watch(downloadedFilesProvider).value ?? const {};
    final reciterID = ref.watch(currentReciterProvider)?.id;
    final recitationID = ref.watch(currentRecitationProvider);
    bool isDownloaded(int id) =>
        reciterID != null &&
        recitationID != null &&
        downloaded.contains(
          downloadFileName(
            reciterID: reciterID,
            recitationID: recitationID,
            surahID: id,
          ),
        );

    // The whole Home page scrolls, so the grid takes its full height
    // instead of nesting a second scroll view whose end sits off screen.
    return surahs.when(
      data: (data) {
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          scrollCacheExtent: const ScrollCacheExtent.pixels(100),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 160,
          ),
          itemCount: data.length,
          itemBuilder: (context, index) {
            return ContextMenuRegion(
              contextMenu: GenericContextMenu(
                buttonConfigs: [
                  ContextMenuButtonConfig(
                    'تشغيل التالي',
                    onPressed: () async {
                      await ref
                          .read(playerProvider.notifier)
                          .addItemNext(data[index].id);
                    },
                  ),
                  ContextMenuButtonConfig(
                    'اضافة في القائمة التشغيل',
                    onPressed: () async {
                      await ref
                          .read(playerProvider.notifier)
                          .addToQueue(surahID: data[index].id);
                    },
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: HoverBuilder(
                  builder: (isHovered) {
                    return InkWell(
                      onTap: () async {
                        await ref
                            .read(playerProvider.notifier)
                            .play(surahID: data[index].id);
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Stack(
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeIn,
                              decoration: BoxDecoration(
                                color: getCardColor(
                                  context: context,
                                  downloadState: downlaodState,
                                  downloadingSurahID: downloadingSurahID,
                                  index: index,
                                  isHovered: isHovered,
                                  surahID: surahID,
                                ),
                              ),
                              child: Stack(
                                alignment: Alignment.centerLeft,
                                children: [
                                  Positioned(
                                    left: -70,
                                    child: VectorGraphic(
                                      loader: const AssetBytesLoader(
                                        'assets/img/svg/shape.svg',
                                      ),
                                      width: 130,
                                      colorFilter: ColorFilter.mode(
                                        isHovered ||
                                                isSurahPlaying(
                                                  index: index,
                                                  surahID: surahID,
                                                )
                                            ? Theme.of(context)
                                                  .colorScheme
                                                  .onPrimary
                                                  .withValues(alpha: 0.1)
                                            : Theme.of(context)
                                                  .colorScheme
                                                  .onPrimaryContainer
                                                  .withValues(alpha: 0.1),
                                        BlendMode.srcIn,
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceEvenly,
                                      children: [
                                        Flexible(
                                          child: Align(
                                            alignment: Alignment.topRight,
                                            child: Text(
                                              data[index].name,
                                              style: TextStyle(
                                                color: getCardForeground(
                                                  isHovered: isHovered,
                                                  context: context,
                                                  surahID: surahID,
                                                  index: index,
                                                ),
                                                fontWeight:
                                                    isHovered ||
                                                        isSurahPlaying(
                                                          surahID: surahID,
                                                          index: index,
                                                        )
                                                    ? FontWeight.bold
                                                    : null,
                                              ),
                                            ),
                                          ),
                                        ),
                                        Flexible(
                                          child: Align(
                                            alignment: Alignment.topLeft,
                                            child: Text(
                                              data[index].name,
                                              style: TextStyle(
                                                color: getCardForeground(
                                                  isHovered: isHovered,
                                                  context: context,
                                                  surahID: surahID,
                                                  index: index,
                                                ),
                                                fontWeight:
                                                    isHovered ||
                                                        isSurahPlaying(
                                                          surahID: surahID,
                                                          index: index,
                                                        )
                                                    ? FontWeight.bold
                                                    : null,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Positioned(
                                    top: 5,
                                    left: 0,
                                    child: PopupMenuButton(
                                      iconColor:
                                          isHovered ||
                                              isSurahPlaying(
                                                index: index,
                                                surahID: surahID,
                                              )
                                          ? Theme.of(context)
                                                .colorScheme
                                                .onPrimary
                                          : null,

                                      itemBuilder: (context) => [
                                        PopupMenuItem<String>(
                                          child: const Text('اضافة التالي'),
                                          onTap: () {
                                            unawaited(
                                              ref
                                                  .read(playerProvider.notifier)
                                                  .addItemNext(data[index].id),
                                            );
                                          },
                                        ),
                                        PopupMenuItem<String>(
                                          child: const Text(
                                            'اضافة في قائمة التشغيل',
                                          ),
                                          onTap: () {
                                            unawaited(
                                              ref
                                                  .read(playerProvider.notifier)
                                                  .addToQueue(
                                                    surahID: data[index].id,
                                                  ),
                                            );
                                          },
                                        ),
                                        if (isDownloaded(data[index].id))
                                          PopupMenuItem<String>(
                                            enabled: false,
                                            child: Row(
                                              spacing: 8,
                                              children: [
                                                const Icon(
                                                  Icons.download_done,
                                                  size: 18,
                                                ),
                                                Text(context.tr.downloaded),
                                              ],
                                            ),
                                          )
                                        else
                                          PopupMenuItem<String>(
                                            child: const Text('تحميل السورة'),
                                            onTap: () async {
                                              final height = ref.read(
                                                downloadHeightProvider,
                                              );
                                              final surah = data[index];
                                              ref
                                                  .read(
                                                    downloadHeightProvider
                                                        .notifier,
                                                  )
                                                  .state = height == 100
                                                  ? 0
                                                  : 100;
                                              ref
                                                      .read(
                                                        downloadSurahProvider
                                                            .notifier,
                                                      )
                                                      .state =
                                                  surah;
                                              final downloadState = ref
                                                  .read(downloadAudioProvider)
                                                  ?.downloadState;
                                              if (downloadState !=
                                                  DownloadState.downloading) {
                                                await ref
                                                    .read(
                                                      downloadAudioProvider
                                                          .notifier,
                                                    )
                                                    .downloadSurah(
                                                      surahID: surah.id,
                                                    );
                                              }
                                            },
                                          ),
                                        PopupMenuItem<String>(
                                          child: const Text('اقرأ السورة'),
                                          onTap: () {
                                            unawaited(
                                              context.pushNamed(
                                                'Reading',
                                                extra: data[index],
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Visibility(
                            //   visible: isSurahPlaying(
                            //     index: index,
                            //     surahID: surahID,
                            //   ),
                            //   child: BackdropFilter(
                            //     filter: ui.ImageFilter.blur(
                            //       sigmaX: 10,
                            //       sigmaY: 10,
                            //     ),
                            //     child: Container(
                            //       decoration: BoxDecoration(
                            //         gradient: LinearGradient(
                            //           begin: Alignment.topLeft,
                            //           end: Alignment.bottomRight,
                            //           colors: [
                            //             Theme.of(
                            //               context,
                            //             ).colorScheme.primaryContainer,
                            //             Theme.of(context)
                            //                 .colorScheme
                            //                 .secondaryContainer
                            //                 .withValues(alpha: 0.5),
                            //           ],
                            //         ),
                            //       ),
                            //     ),
                            //   ),
                            // ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        );
      },
      error: (e, _) {
        debugPrint('Error: $e');
        return Container(
          height: 200,
          margin: const EdgeInsets.all(8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: Theme.of(context).colorScheme.primaryContainer
                .withValues(alpha: 0.3),
          ),
          child: ToolTipIconButton(
            message: 'اعادة المحاولة',
            onPressed: () {
              ref.invalidate(fetchAllChaptersProvider);
            },
            icon: const Icon(Icons.refresh_outlined),
          ),
        );
      },
      loading: () {
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          scrollCacheExtent: const ScrollCacheExtent.pixels(100),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 160,
          ),
          itemCount: 100,
          itemBuilder: (context, index) {
            return Padding(
              padding: const EdgeInsets.all(8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: Theme.of(context).colorScheme.primaryContainer
                        .withValues(alpha: 0.3),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
