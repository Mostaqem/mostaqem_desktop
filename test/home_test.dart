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

/// Pumps the real Home screen in Arabic, with the network, player and disk
/// replaced by fixed data.
Future<void> _pumpHome(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(1280, 780));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        fetchAllChaptersProvider.overrideWith((ref) async => _surahs),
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

/// Lets the async providers resolve and the fade-ins finish. Not
/// pumpAndSettle: the search hint animates forever.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  group('Home screen', () {
    testWidgets('shows the Hijri date and the surah grid', (tester) async {
      await _pumpHome(tester);

      expect(find.text('تاريخ اليوم'), findsOneWidget);
      expect(find.byType(HijriDateWidget), findsOneWidget);
      // Each grid card draws its name in two Text widgets.
      expect(find.text('الفاتحة'), findsWidgets);
      expect(find.text('البقرة'), findsWidgets);
    });

    testWidgets('search filters the surahs', (tester) async {
      await _pumpHome(tester);
      expect(find.text('ماذا تريد ان تسمع؟'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'بقر');
      await _settle(tester);
      expect(find.text('البقرة'), findsOneWidget);
      expect(find.text('الفاتحة'), findsNothing, reason: 'grid is replaced');

      await tester.enterText(find.byType(TextField).first, 'غغغ');
      await _settle(tester);
      expect(find.text('البقرة'), findsNothing);
      expect(find.text('الفاتحة'), findsNothing);
    });
  });
}
