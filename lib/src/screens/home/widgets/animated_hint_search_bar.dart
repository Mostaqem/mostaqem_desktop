import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostaqem/src/screens/home/data/search_history_item.dart';
import 'package:mostaqem/src/screens/home/providers/search_history_provider.dart';
import 'package:mostaqem/src/screens/navigation/repository/player_repository.dart';
import 'package:mostaqem/src/screens/navigation/widgets/providers/playing_provider.dart';
import 'package:mostaqem/src/screens/reciters/providers/reciters_repository.dart';

class AnimatedHintSearchBar extends ConsumerStatefulWidget {
  const AnimatedHintSearchBar({
    required this.onChanged,
    required this.trailing,
    required this.hintTexts,
    this.query,
    super.key,
  });

  /// The current search query; when it is cleared, the bar's text is too.
  final String? query;

  final void Function(String) onChanged;
  final List<Widget> trailing;
  final List<String> hintTexts;

  @override
  ConsumerState<AnimatedHintSearchBar> createState() =>
      _AnimatedHintSearchBarState();
}

class _AnimatedHintSearchBarState extends ConsumerState<AnimatedHintSearchBar> {
  Timer? _timer;
  int _currentHintIndex = 0;
  final SearchController _searchController = SearchController();
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (mounted) {
        setState(() {
          _currentHintIndex = (_currentHintIndex + 1) % widget.hintTexts.length;
        });
      }
    });
  }

  @override
  void didUpdateWidget(AnimatedHintSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((widget.query ?? '').isEmpty && _searchController.text.isNotEmpty) {
      _searchController.clear();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final historyAsync = ref.watch(searchHistoryProvider);

    return SearchAnchor(
      searchController: _searchController,
      // Typing leaves the history view: search with the text and keep typing
      // in the bar, whose results show in the page below.
      viewOnChanged: (value) {
        _searchController.closeView(value);
        widget.onChanged(value);
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _focusNode.requestFocus(),
        );
      },
      builder: (context, controller) {
        return SearchBar(
          controller: controller,
          focusNode: _focusNode,
          onTap: () {
            controller.openView();
          },
          onChanged: (value) {
            widget.onChanged(value);
          },
          elevation: const WidgetStatePropertyAll<double>(0),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          ),
          trailing: widget.trailing,
          hintText: widget.hintTexts[_currentHintIndex],
        );
      },
      suggestionsBuilder: (context, controller) {
        return historyAsync.when(
          data: (history) {
            if (history.isEmpty) {
              return [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: Text('لا توجد عمليات بحث حديثة')),
                ),
              ];
            }
            return history.map((item) {
              return ListTile(
                leading: Icon(
                  Icons.history,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                title: Text(item.itemName),
                subtitle: Text(
                  item.type == SearchType.surah ? 'سورة' : 'قارئ',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontSize: 12,
                  ),
                ),
                onTap: () async {
                  controller.closeView('');

                  if (item.type == SearchType.surah) {
                    await ref
                        .read(playerProvider.notifier)
                        .play(surahID: item.itemId);
                  } else {
                    final reciter = await ref.read(
                      fetchReciterProvider(id: item.itemId).future,
                    );
                    ref.read(userReciterProvider.notifier).setReciter(reciter);
                    final surah = ref.read(currentSurahProvider);
                    if (surah != null) {
                      await ref
                          .read(playerProvider.notifier)
                          .play(surahID: surah.id);
                    }
                  }
                },
              );
            }).toList();
          },
          loading: () => [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
          error: (err, stack) => [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: Text('حدث خطأ في تحميل السجل')),
            ),
          ],
        );
      },
    );
  }
}
