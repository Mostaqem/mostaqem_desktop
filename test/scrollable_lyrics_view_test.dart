import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostaqem/src/screens/fullscreen/widgets/scrollable_lyrics_view.dart';
import 'package:mostaqem/src/screens/navigation/repository/lyrics_repository.dart';
import 'package:mostaqem/src/screens/reading/data/script.dart';

/// Fixes the ayah the player is on.
class _AtAyah extends CurrentAyahIndex {
  _AtAyah(this.ayah);
  final int ayah;

  @override
  int build() => ayah;
}

final List<Script> _baqara = [
  for (var i = 1; i <= 286; i++) Script(verse: 'آية $i', verseNumber: i),
];

/// Shows the lyrics of [scripts] with the player on verse [ayah].
Future<void> _pumpLyrics(
  WidgetTester tester, {
  required int ayah,
  List<Script> scripts = const [],
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        surahScriptsProvider.overrideWith((ref) async => scripts),
        currentAyahIndexProvider.overrideWith(() => _AtAyah(ayah)),
      ],
      child: const MaterialApp(home: Scaffold(body: ScrollableLyricsView())),
    ),
  );
  await tester.pump(); // scripts load
  await tester.pump(); // post-frame ensureVisible starts
  await tester.pump(const Duration(seconds: 1));
}

/// Whether verse [number] is inside the visible lyrics area.
bool _onScreen(WidgetTester tester, int number) {
  // (?!\d): verse 1 must not also match verse 10 or 100.
  final ayah = tester.getRect(
    find.textContaining(RegExp('آية $number(?!\\d)')),
  );
  return tester.getRect(find.byType(ScrollableLyricsView)).overlaps(ayah);
}

void main() {
  for (final ayah in [1, 250, 286]) {
    testWidgets('a seek to ayah $ayah scrolls it into view', (tester) async {
      await _pumpLyrics(tester, ayah: ayah, scripts: _baqara);
      expect(_onScreen(tester, ayah), isTrue);
    });
  }

  testWidgets('a seek far away leaves the first ayah off screen', (
    tester,
  ) async {
    await _pumpLyrics(tester, ayah: 286, scripts: _baqara);
    expect(_onScreen(tester, 1), isFalse);
  });

  testWidgets('a verse that is not in the surah does not crash', (
    tester,
  ) async {
    await _pumpLyrics(tester, ayah: 999, scripts: _baqara);
    expect(tester.takeException(), isNull);
    expect(_onScreen(tester, 1), isTrue, reason: 'stays at the top');
  });

  testWidgets('a surah without lyrics says so', (tester) async {
    await _pumpLyrics(tester, ayah: 1);
    expect(find.text('No lyrics available'), findsOneWidget);
  });
}
