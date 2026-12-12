import 'dart:async';
import 'dart:developer';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostaqem/src/core/posthog/posthog.dart';
import 'package:mostaqem/src/core/screens/screens.dart';
import 'package:mostaqem/src/core/translations/translations_repository.dart';
import 'package:mostaqem/src/screens/navigation/data/album.dart';
import 'package:mostaqem/src/screens/navigation/repository/player_repository.dart';
import 'package:mostaqem/src/screens/offline/repository/offline_repository.dart';
import 'package:mostaqem/src/shared/widgets/async_widget.dart';
import 'package:mostaqem/src/shared/widgets/snackbar.dart';
import 'package:mostaqem/src/shared/widgets/tooltip_icon.dart';
import 'package:vector_graphics/vector_graphics_compat.dart';

class DownloadsScreen extends ConsumerWidget {
  const DownloadsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      height: double.infinity,
      padding: const .all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: .circular(12),
      ),

      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            Expanded(
              child: Consumer(
                builder: (context, ref, child) {
                  final localAudio = ref.watch(getLocalAudioProvider);

                  return AsyncWidget(
                    value: localAudio,
                    error: (e, s) {
                      log('Offline Error', error: e, stackTrace: s);
                      // Missing folder, or no access to it (sandbox, ACLs).
                      if (e is FileSystemException) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            spacing: 16,
                            children: [
                              const Text(
                                'Download folder may be deleted or moved '
                                'somewhere, You can change it in settings',
                              ),
                              ElevatedButton(
                                onPressed: () => context.push('/settings'),
                                child: const Text('Settings'),
                              ),
                            ],
                          ),
                        );
                      }
                      return const Center(child: Text('Error'));
                    },
                    data: (data) {
                      if (data.isEmpty) return const _EmptyDownloads();
                      return ListView.separated(
                        itemCount: data.length,
                        separatorBuilder: (context, _) => const Divider(),
                        itemBuilder: (context, index) {
                          return ListTile(
                            title: Text(data[index].surah.name),
                            subtitle: Text(
                              [
                                data[index].reciter.name,
                                data[index].tilawaName,
                              ].nonNulls.join(' · '),
                            ),
                            onTap: () {
                              unawaited(
                                ref
                                    .read(playerProvider.notifier)
                                    .localPlay(
                                      album: data[index].copyWith(
                                        isLocal: true,
                                      ),
                                    ),
                              );
                            },
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ToolTipIconButton(
                                  message: 'اقرأ السورة',
                                  onPressed: () {
                                    unawaited(
                                      context.pushNamed(
                                        'Reading',
                                        extra: data[index].surah,
                                      ),
                                    );
                                  },
                                  icon: const VectorGraphic(
                                    loader: AssetBytesLoader(
                                      'assets/img/svg/read.svg',
                                    ),
                                    width: 16,
                                  ),
                                ),
                                ToolTipIconButton(
                                  message: context.tr.delete,
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () => unawaited(
                                    _confirmDelete(context, ref, data[index]),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }
}

Future<void> _confirmDelete(
  BuildContext context,
  WidgetRef ref,
  Album album,
) async {
  final confirmed = await showAdaptiveDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      content: Text(context.tr.delete_download_confirm(album.surah.name)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(context.tr.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(context.tr.delete),
        ),
      ],
    ),
  );
  if (confirmed != true) return;
  try {
    await ref.read(offlineRepo).deleteAudio(album.url);
    captureEvent('download_deleted');
    ref
      ..invalidate(getLocalAudioProvider)
      ..invalidate(downloadedFilesProvider);
  } on FileSystemException catch (e) {
    log('[Delete download]', error: e);
    if (!context.mounted) return;
    appSnackBar(context, message: context.tr.delete_download_failed);
  }
}

class _EmptyDownloads extends ConsumerWidget {
  const _EmptyDownloads();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          CircleAvatar(
            radius: 48,
            backgroundColor: colors.primaryContainer,
            child: Icon(
              Icons.download_for_offline_outlined,
              size: 48,
              color: colors.onPrimaryContainer,
            ),
          ),
          Text(context.tr.no_downloads_yet, style: text.titleMedium),
          Text(
            context.tr.no_downloads_hint,
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 4),
          FilledButton.tonal(
            onPressed: () => ref.read(indexScreenProvider.notifier).state = 0,
            child: Text(context.tr.browse_surahs),
          ),
        ],
      ),
    );
  }
}
