import 'dart:async';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostaqem/src/core/translations/languages.dart';
import 'package:mostaqem/src/core/translations/translations_repository.dart';
import 'package:mostaqem/src/screens/settings/appearance/apperance.dart';
import 'package:mostaqem/src/screens/settings/download/download_options.dart';
import 'package:mostaqem/src/screens/settings/startup/startup_options.dart';
import 'package:mostaqem/src/shared/cache/cache_helper.dart';
import 'package:mostaqem/src/shared/widgets/back_button.dart';
import 'package:mostaqem/src/shared/widgets/snackbar.dart';
import 'package:mostaqem/src/shared/widgets/window_buttons.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Stack(
        alignment: Alignment.topCenter,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 80, bottom: 100),
            child: Container(
              height: double.infinity,
              margin: const .all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainer,
                borderRadius: .circular(12),
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr.settings,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 52),
                          const LanguageSetting(),
                          const SizedBox(height: 15),

                          const Divider(),
                          const SizedBox(height: 15),

                          const StartupOptions(),
                          const SizedBox(height: 15),

                          const Divider(),

                          const SizedBox(height: 15),
                          const DownloadOptions(),
                          const SizedBox(height: 15),

                          const Divider(),

                          const SizedBox(height: 15),
                          Text(
                            context.tr.appearance,
                            style: TextStyle(
                              fontSize: 16,
                              color: Theme.of(context).colorScheme.secondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const ApperanceSettings(),
                          const SizedBox(height: 15),

                          const Divider(),

                          const SizedBox(height: 15),
                          Text(
                            context.tr.temp_files,
                            style: TextStyle(
                              fontSize: 16,
                              color: Theme.of(context).colorScheme.secondary,
                            ),
                          ),
                          const SizedBox(height: 8),

                          ElevatedButton(
                            onPressed: () {
                              unawaited(CacheHelper.clear());
                              unawaited(DefaultCacheManager().emptyCache());
                              appSnackBar(
                                context,
                                message: context.tr.delete_files_successfully,
                              );
                            },
                            child: Text(context.tr.delete_files),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          ),
          const Column(
            children: [WindowButtons(), SizedBox(height: 10), AppBackButton()],
          ),
        ],
      ),
    );
  }
}

class LanguageSetting extends StatelessWidget {
  const LanguageSetting({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          context.tr.language,
          style: TextStyle(
            fontSize: 16,
            color: Theme.of(context).colorScheme.secondary,
          ),
        ),
        Consumer(
          builder: (context, ref, child) {
            final language = ref.watch(localeProvider).languageCode;

            return DropdownButton(
              value: language,
              items: Language.values.toItems(),
              onChanged: (language) {
                ref.read(localeProvider.notifier).setLocale(Locale(language!));
              },
            );
          },
        ),
      ],
    );
  }
}
