import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostaqem/src/screens/fullscreen/widgets/scrollable_lyrics_view.dart';
import 'package:mostaqem/src/screens/navigation/repository/lyrics_repository.dart';
import 'package:mostaqem/src/screens/reading/data/script.dart';

class _FarAyah extends CurrentAyahIndex {
  @override
  int build() => 250;
}

void main() {
  testWidgets('a seek to a far ayah scrolls it into view', (tester) async {
    final scripts = [
      for (var i = 1; i <= 286; i++) Script(verse: 'آية $i', verseNumber: i),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          surahScriptsProvider.overrideWith((ref) async => scripts),
          currentAyahIndexProvider.overrideWith(_FarAyah.new),
        ],
        child: const MaterialApp(home: Scaffold(body: ScrollableLyricsView())),
      ),
    );
    await tester.pump(); // scripts load
    await tester.pump(); // post-frame ensureVisible starts
    await tester.pump(const Duration(seconds: 1));

    final ayah = tester.getRect(find.textContaining('آية 250'));
    final screen = tester.getRect(find.byType(ScrollableLyricsView));
    expect(screen.overlaps(ayah), isTrue);
  });
}
