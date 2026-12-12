import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostaqem/src/screens/home/data/surah.dart';
import 'package:mostaqem/src/screens/home/home_screen.dart';
import 'package:mostaqem/src/screens/home/providers/home_providers.dart';
import 'package:mostaqem/src/screens/home/widgets/hijri_date_widget.dart';
import 'package:mostaqem/src/screens/navigation/widgets/providers/playing_provider.dart';
import 'package:mostaqem/src/screens/offline/repository/offline_repository.dart';
import 'package:mostaqem/src/screens/reciters/providers/reciters_repository.dart';
import 'package:mostaqem/src/shared/I10n/app_localizations.dart';

const _surahs = [
  Surah(id: 1, name: 'الفاتحة', revelationPlace: 1),
  Surah(id: 2, name: 'البقرة', revelationPlace: 2),
];

/// Lets the async providers resolve and the fade-ins finish. Not
/// pumpAndSettle: the search hint animates forever.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// Pumps the real Home screen in Arabic, with the network, player and disk
/// replaced by fixed data. [surahs] stands in for the surah list request.
Future<void> _pumpHome(
  WidgetTester tester, {
  Future<List<Surah>> Function() surahs = _allSurahs,
}) async {
  await tester.binding.setSurfaceSize(const Size(1280, 780));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      // A failed request shows its error at once instead of retrying.
      retry: (_, _) => null,
      overrides: [
        fetchAllChaptersProvider.overrideWith((ref) => surahs()),
        searchReciterProvider.overrideWith((ref, query) async => const []),
        downloadedFilesProvider.overrideWith((ref) async => const {}),
        // Keep the media_kit player from being created.
        currentSurahProvider.overrideWithValue(null),
        currentReciterProvider.overrideWithValue(null),
        currentRecitationProvider.overrideWithValue(null),
      ],
      child: const MaterialApp(
        locale: Locale('ar'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Material(child: HomeScreen()),
      ),
    ),
  );
  await _settle(tester);
}

Future<List<Surah>> _allSurahs() async => _surahs;

Future<void> _search(WidgetTester tester, String query) async {
  await tester.enterText(find.byType(TextField).first, query);
  await _settle(tester);
}

final Finder _retry = find.byIcon(Icons.refresh_outlined);

void main() {
  group('Home screen grid', () {
    testWidgets('shows the Hijri date and every surah', (tester) async {
      await _pumpHome(tester);

      expect(find.text('تاريخ اليوم'), findsOneWidget);
      expect(find.byType(HijriDateWidget), findsOneWidget);
      // Each grid card draws its name in two Text widgets.
      expect(find.text('الفاتحة'), findsWidgets);
      expect(find.text('البقرة'), findsWidgets);
      expect(_retry, findsNothing);
    });

    testWidgets('while loading shows no surahs and no error', (tester) async {
      final never = Completer<List<Surah>>();
      await _pumpHome(tester, surahs: () => never.future);

      expect(find.text('الفاتحة'), findsNothing);
      expect(_retry, findsNothing);
      expect(find.text('تاريخ اليوم'), findsOneWidget, reason: 'page drawn');
    });

    testWidgets('an empty list shows no surahs and no error', (tester) async {
      await _pumpHome(tester, surahs: () async => const []);

      expect(find.text('الفاتحة'), findsNothing);
      expect(_retry, findsNothing);
    });

    testWidgets('a failed request shows retry, which loads the surahs', (
      tester,
    ) async {
      var calls = 0;
      await _pumpHome(
        tester,
        surahs: () async {
          if (++calls == 1) throw Exception('offline');
          return _surahs;
        },
      );
      expect(_retry, findsOneWidget);
      expect(find.text('الفاتحة'), findsNothing);

      await tester.tap(_retry);
      await _settle(tester);

      expect(calls, 2);
      expect(_retry, findsNothing);
      expect(find.text('الفاتحة'), findsWidgets);
    });
  });

  group('Home screen search', () {
    testWidgets('shows the hint before typing', (tester) async {
      await _pumpHome(tester);
      expect(find.text('ماذا تريد ان تسمع؟'), findsOneWidget);
      expect(find.byIcon(Icons.search), findsOneWidget);
      expect(find.byIcon(Icons.close), findsNothing);
    });

    testWidgets('a match shows only that surah', (tester) async {
      await _pumpHome(tester);
      await _search(tester, 'بقر');

      expect(find.text('البقرة'), findsOneWidget);
      expect(find.text('الفاتحة'), findsNothing, reason: 'grid is replaced');
    });

    testWidgets('no match shows no surahs', (tester) async {
      await _pumpHome(tester);
      // Prove results load first, so the empty check below is meaningful.
      await _search(tester, 'بقر');
      expect(find.text('البقرة'), findsOneWidget);

      await _search(tester, 'غغغ');
      expect(find.text('البقرة'), findsNothing);
      expect(find.text('الفاتحة'), findsNothing);
    });

    testWidgets('ه finds ة, so common spellings still match', (tester) async {
      await _pumpHome(tester);
      await _search(tester, 'البقره');
      expect(find.text('البقرة'), findsOneWidget);

      await _search(tester, 'الفاتحه');
      expect(find.text('الفاتحة'), findsOneWidget);
    });

    testWidgets('hamza forms of alef match a plain alef', (tester) async {
      await _pumpHome(tester);
      await _search(tester, 'إلفاتحة');
      expect(find.text('الفاتحة'), findsOneWidget);
    });

    testWidgets('a search matches part of a name anywhere', (tester) async {
      await _pumpHome(tester);
      // Both names contain "ال"; the results list has one Text per surah.
      await _search(tester, 'ال');
      expect(find.text('الفاتحة'), findsOneWidget);
      expect(find.text('البقرة'), findsOneWidget);
    });

    testWidgets('✕ clears the search and brings the grid back', (tester) async {
      await _pumpHome(tester);
      await _search(tester, 'بقر');
      expect(find.byIcon(Icons.close), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close));
      await _settle(tester);

      expect(find.byIcon(Icons.close), findsNothing);
      expect(find.text('الفاتحة'), findsWidgets, reason: 'grid is back');
    });
  });
}
