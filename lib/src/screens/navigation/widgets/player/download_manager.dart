import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostaqem/src/screens/home/data/surah.dart';
import 'package:mostaqem/src/screens/navigation/data/album.dart';
import 'package:mostaqem/src/screens/navigation/repository/download_repository.dart';
import 'package:mostaqem/src/shared/widgets/tooltip_icon.dart';

final downloadHeightProvider = StateProvider<double>((ref) => 0);
final downloadSurahProvider = StateProvider<Surah?>((ref) => null);

class DownloadManagerWidget extends ConsumerWidget {
  const DownloadManagerWidget({super.key});

  double adjustProgress(double progress) {
    if (progress.isNaN || progress.isInfinite) {
      return 0;
    }
    return progress;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(downloadAudioProvider)?.count ?? 0;
    final total = ref.watch(downloadAudioProvider)?.total ?? 1;
    final progress = count / total;
    final height = ref.watch(downloadHeightProvider);
    final isCancelled = ref.watch(cancelTokenProvider).isCancelled;
    final album = ref.watch(downloadAudioProvider)?.album;
    // Before the album is fetched only the surah is known.
    final surahName =
        album?.surah.name ?? ref.watch(downloadSurahProvider)?.name ?? '';
    final details = [
      album?.reciter.name,
      album?.tilawaName,
    ].nonNulls.join(' · ');
    final textTheme = Theme.of(context).textTheme;

    return Positioned(
      bottom: 105,
      left: 100,
      child: AnimatedContainer(
        width: 400,
        duration: const Duration(milliseconds: 150),
        height: height,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.secondaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(8),
          // Full-height layout, clipped while the panel animates open.
          child: OverflowBox(
            minHeight: 84,
            maxHeight: 84,
            alignment: Alignment.topCenter,
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    image: DecorationImage(
                      fit: BoxFit.cover,
                      image: CachedNetworkImageProvider(
                        'https://img.freepik.com/premium-photo/illustration-mosque-with-crescent-moon-stars-simple-shapes-minimalist-flat-design_217051-15556.jpg',
                        errorListener: (_) {},
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        surahName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall,
                      ),
                      if (details.isNotEmpty)
                        Text(
                          details,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall,
                        ),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: isCancelled ? 0 : adjustProgress(progress),
                      ),
                    ],
                  ),
                ),
                Visibility(
                  visible: height != 0,
                  child: isCancelled
                      ? ToolTipIconButton(
                          message: 'تحميل',
                          onPressed: () {
                            ref.invalidate(cancelTokenProvider);

                            // Retry the surah that was being downloaded, which
                            // may differ from the one playing now.
                            final surah = ref.read(downloadSurahProvider);
                            final notifier = ref.read(
                              downloadAudioProvider.notifier,
                            );
                            unawaited(
                              surah == null
                                  ? notifier.download()
                                  : notifier.downloadSurah(surahID: surah.id),
                            );
                          },
                          icon: const Icon(Icons.download_rounded),
                        )
                      : CloseButton(
                          onPressed: () {
                            ref.read(cancelTokenProvider).cancel();
                            ref.invalidate(downloadAudioProvider);
                            ref.read(downloadHeightProvider.notifier).state = 0;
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
