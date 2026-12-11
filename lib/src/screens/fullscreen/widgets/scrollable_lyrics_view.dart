import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostaqem/src/screens/navigation/repository/lyrics_repository.dart';
import 'package:mostaqem/src/screens/reading/reading_screen.dart';

/// A scrollable lyrics widget that displays all lyrics with the current line
/// highlighted.
class ScrollableLyricsView extends ConsumerStatefulWidget {
  const ScrollableLyricsView({super.key});

  @override
  ConsumerState<ScrollableLyricsView> createState() =>
      _ScrollableLyricsViewState();
}

class _ScrollableLyricsViewState extends ConsumerState<ScrollableLyricsView> {
  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> _ayahKeys = {};

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToCurrentAyah(int index) {
    if (!_ayahKeys.containsKey(index)) return;

    final key = _ayahKeys[index];
    final context = key?.currentContext;

    if (context != null) {
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        alignment: 0.4,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scriptsAsync = ref.watch(surahScriptsProvider);
    final currentIndex = ref.watch(currentAyahIndexProvider);

    return scriptsAsync.when(
      data: (scripts) {
        if (scripts == null || scripts.isEmpty) {
          return Center(
            child: Text(
              'No lyrics available',
              style: GoogleFonts.amiri(
                fontSize: 20,
                color: theme.colorScheme.onPrimaryContainer.withValues(
                  alpha: 0.5,
                ),
              ),
            ),
          );
        }

        for (var i = 0; i < scripts.length; i++) {
          _ayahKeys.putIfAbsent(i, GlobalKey.new);
        }

        final activeScriptIndex = currentIndex >= 0
            ? scripts.indexWhere((s) => s.verseNumber == currentIndex)
            : -1;
        if (activeScriptIndex >= 0) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _scrollToCurrentAyah(activeScriptIndex);
          });
        }

        return ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
          // Not a lazy ListView: ensureVisible needs the target ayah built, and
          // after a long seek it is far off-screen. A surah is at most 286
          // ayahs, so building them all is cheap.
          child: SingleChildScrollView(
            controller: _scrollController,
            padding: EdgeInsets.symmetric(
              vertical: MediaQuery.heightOf(context) / 2.5,
              horizontal: 40,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, script) in scripts.indexed)
                  Padding(
                    key: _ayahKeys[index],
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                      style: TextStyle(
                        fontFamily: 'Uthmani',
                        fontWeight: script.verseNumber == currentIndex
                            ? FontWeight.w900
                            : FontWeight.w600,
                        fontSize: script.verseNumber == currentIndex ? 54 : 24,
                        color: script.verseNumber == currentIndex
                            ? theme.colorScheme.surface
                            : theme.colorScheme.surface.withValues(alpha: 0.4),
                        height: 1.8,
                      ),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: script.verse),
                            const TextSpan(text: ' '),
                            TextSpan(
                              text: script.verseNumber
                                  .toString()
                                  .toArabicNumbers,
                            ),
                          ],
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
      loading: () => Center(
        child: CircularProgressIndicator(color: theme.colorScheme.primary),
      ),
      error: (error, stack) => Center(
        child: Text(
          'Error loading lyrics',
          style: GoogleFonts.amiri(
            fontSize: 20,
            color: theme.colorScheme.error,
          ),
        ),
      ),
    );
  }
}
