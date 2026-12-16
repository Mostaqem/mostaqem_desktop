import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostaqem/src/core/routes/routes.dart';
import 'package:mostaqem/src/screens/home/widgets/animated_hint_search_bar.dart';
import 'package:mostaqem/src/shared/I10n/app_localizations.dart';
import 'package:mostaqem/src/shared/widgets/shortcuts/shortcuts_enum.dart';
import 'package:mostaqem/src/shared/widgets/shortcuts/shortcuts_widgets.dart';

void main() {
  testWidgets('Space reaches a focused text field, not play/pause', (
    tester,
  ) async {
    var played = 0;
    var muted = 0;
    await tester.pumpWidget(
      // Shortcuts sit above the routes, as in app.dart.
      MaterialApp(
        builder: (context, child) => CallbackShortcuts(
          bindings: {
            ShortcutsEnum.playPause.activator: () => played++,
            ShortcutsEnum.mute.activator: () => muted++,
          },
          child: child!,
        ),
        home: const Material(child: TextField()),
      ),
    );

    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(played, 0, reason: 'typing a space must not toggle playback');

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyM);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(muted, 1, reason: 'Ctrl shortcuts still work while typing');

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(played, 1, reason: 'Space toggles playback outside text fields');
  });

  testWidgets('typing in the history view searches and keeps the bar', (
    tester,
  ) async {
    final queries = <String>[];
    Widget app(String? query) => ProviderScope(
      child: MaterialApp(
        home: Material(
          child: AnimatedHintSearchBar(
            query: query,
            onChanged: queries.add,
            trailing: const [],
            hintTexts: const ['hint'],
          ),
        ),
      ),
    );
    await tester.pumpWidget(app(null));

    await tester.tap(find.byType(SearchBar));
    await tester.pump(const Duration(seconds: 1));
    // The history view adds a second text field on top.
    expect(find.byType(TextField), findsNWidgets(2));

    await tester.enterText(find.byType(TextField).last, 'ا');
    await tester.pump(const Duration(seconds: 1));
    expect(queries, ['ا']);
    expect(find.byType(TextField), findsOneWidget, reason: 'view closed');
    final bar = tester.widget<TextField>(find.byType(TextField));
    expect(bar.focusNode!.hasFocus, isTrue, reason: 'cursor back in the bar');
    expect(bar.controller!.text, 'ا');

    await tester.enterText(find.byType(TextField), 'ال ب');
    expect(queries.last, 'ال ب');

    // A rebuild with the live query keeps the text; clearing it (✕) empties it.
    await tester.pumpWidget(app('ال ب'));
    expect(bar.controller!.text, 'ال ب');
    await tester.pumpWidget(app(null));
    expect(bar.controller!.text, isEmpty);
  });

  testWidgets('every shortcut gets a binding', (tester) async {
    // Building the real bindings once crashed the whole app (gray screen).
    late Map<ShortcutActivator, VoidCallback> bindings;
    await tester.pumpWidget(
      ProviderScope(
        child: Consumer(
          builder: (context, ref, _) {
            bindings = shortcutsBindings(context, ref);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(bindings, hasLength(ShortcutsEnum.values.length));
  });

  testWidgets('arrows and Esc reach a focused text field', (tester) async {
    final fired = <ShortcutsEnum>[];
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => CallbackShortcuts(
          bindings: {
            for (final s in [
              ShortcutsEnum.playNext,
              ShortcutsEnum.playPrevious,
              ShortcutsEnum.exitFullscreen,
            ])
              s.activator: () => fired.add(s),
          },
          child: child!,
        ),
        home: const Material(child: TextField()),
      ),
    );

    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(fired, isEmpty, reason: 'they move the cursor while typing');

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(fired, [
      ShortcutsEnum.playNext,
      ShortcutsEnum.playPrevious,
      ShortcutsEnum.exitFullscreen,
    ]);
  });

  testWidgets('F1 through the real bindings opens the shortcuts list', (
    tester,
  ) async {
    // Same layout as app.dart: AppShortcuts in the router's builder, above
    // its Navigator. Also proves the usage-tracking wrapper still runs the
    // real action.
    // A desktop-sized window: the dialog keeps 300 px margins on each side.
    await tester.binding.setSurfaceSize(const Size(1280, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final router = GoRouter(
      routes: [GoRoute(path: '/', builder: (_, _) => const SizedBox())],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [goRouterProvider.overrideWithValue(router)],
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('ar'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) =>
              AppShortcuts(child: Focus(autofocus: true, child: child!)),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('الاختصارات'), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.f1);
    await tester.pumpAndSettle();

    expect(find.text('الاختصارات'), findsOneWidget);
  });

  test('no two shortcuts share a key combination', () {
    final combos = {for (final s in ShortcutsEnum.values) (s.key, s.control)};
    expect(combos, hasLength(ShortcutsEnum.values.length));
  });
}
