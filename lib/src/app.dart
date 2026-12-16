import 'package:context_menus/context_menus.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostaqem/src/core/routes/routes.dart';
import 'package:mostaqem/src/core/theme/theme.dart';
import 'package:mostaqem/src/core/translations/translations_repository.dart';
import 'package:mostaqem/src/core/window/app_window.dart';
import 'package:mostaqem/src/core/window/windows_title_bar.dart';
import 'package:mostaqem/src/screens/navigation/repository/fullscreen_notifier.dart';
import 'package:mostaqem/src/screens/navigation/widgets/player/download_manager.dart';
import 'package:mostaqem/src/screens/navigation/widgets/player/player_widget.dart';
import 'package:mostaqem/src/screens/navigation/widgets/player/recitation_widget.dart';
import 'package:mostaqem/src/screens/settings/appearance/providers/apperance_providers.dart';
import 'package:mostaqem/src/screens/settings/appearance/providers/theme_notifier.dart';
import 'package:mostaqem/src/shared/I10n/app_localizations.dart';
import 'package:mostaqem/src/shared/widgets/shortcuts/shortcuts_widgets.dart';

class MyApp extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(goRouterProvider);
    final userSeedColor = ref.watch(userSeedColorProvider);
    final userTheme = ref.watch(themeProvider);
    final currentLang = ref.watch(localeProvider);
    final isDynamic = ref.watch(isDynamicProvider);
    final isFullScreen = ref.watch(isFullScreenProvider);
    return DynamicColorBuilder(
      builder: (dynamicLight, dynamicDark) {
        return MaterialApp.router(
          routerConfig: router,
          debugShowCheckedModeBanner: false,
          // material_ui's delegates already include Cupertino and Widgets.
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          locale: currentLang,
          builder: (context, child) {
            return WindowsTitleBarColor(
              child: Material(
                child: Column(
                  children: [
                    if (!isFullScreen) const MacTitleBar(),
                    Expanded(
                      child: Overlay(
                        initialEntries: [
                          OverlayEntry(
                            builder: (context) {
                              return AppShortcuts(
                                child: LayoutBuilder(
                                  builder: (context, constraints) {
                                    if (constraints.maxWidth < 620) {
                                      return child!;
                                    }
                                    const playerHeight = 100.0;
                                    final padding = MediaQuery.paddingOf(
                                      context,
                                    );
                                    return Stack(
                                      alignment: Alignment.bottomCenter,
                                      children: [
                                        // Pages run under the player bar; this
                                        // keeps popup menus and snack bars
                                        // above it.
                                        MediaQuery(
                                          data: MediaQuery.of(context).copyWith(
                                            padding: padding.copyWith(
                                              bottom:
                                                  padding.bottom + playerHeight,
                                            ),
                                          ),
                                          child: child!,
                                        ),
                                        const SizedBox(
                                          height: playerHeight,
                                          child: PlayerWidget(),
                                        ),
                                        const DownloadManagerWidget(),
                                        const RecitationWidget(),
                                      ],
                                    );
                                  },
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
            );
          },
          title: 'Mostaqem',
          themeMode: userTheme,
          theme: dynamicDark != null && isDynamic
              ? ThemeData(
                  colorScheme: dynamicLight,
                  fontFamily: AppTheme.fontFamily,
                )
              : AppTheme.userLightTheme(userSeedColor),
          darkTheme: dynamicDark != null && isDynamic
              ? ThemeData(
                  colorScheme: dynamicDark,
                  fontFamily: AppTheme.fontFamily,
                )
              : AppTheme.userDarkTheme(userSeedColor),
        );
      },
    );
  }
}

class Mostaqem extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return ProviderScope(child: ContextMenuOverlay(child: const MyApp()));
  }
}
