// Test fakes expose call counters for the assertions.
// ignore_for_file: riverpod_lint/avoid_public_notifier_properties

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostaqem/src/screens/fullscreen/widgets/random_background.dart';
import 'package:mostaqem/src/screens/home/providers/home_providers.dart';

class _SlowImage extends FetchRandomImage {
  final pending = Completer<void>();
  int calls = 0;

  @override
  Future<String> build() async => 'a';

  @override
  Future<void> next() {
    calls++;
    return pending.future;
  }
}

void main() {
  emptyBufferTest();
  testWidgets('one tap shows the spinner until next() finishes', (
    tester,
  ) async {
    final fake = _SlowImage();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [fetchRandomImageProvider.overrideWith(() => fake)],
        child: const MaterialApp(
          home: Scaffold(body: NextImageButton(message: 'next')),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);

    await tester.tap(find.byType(IconButton));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    fake.pending.complete();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('taps while loading do not ask for more images', (tester) async {
    final fake = _SlowImage();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [fetchRandomImageProvider.overrideWith(() => fake)],
        child: const MaterialApp(
          home: Scaffold(body: NextImageButton(message: 'next')),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byType(IconButton));
    await tester.pump();
    await tester.tap(find.byType(IconButton), warnIfMissed: false);
    await tester.tap(find.byType(IconButton), warnIfMissed: false);
    await tester.pump();
    expect(fake.calls, 1);

    fake.pending.complete();
    await tester.pump();
    await tester.tap(find.byType(IconButton));
    await tester.pump();
    expect(fake.calls, 2, reason: 'works again once loaded');
  });
}

/// Real next(); build() never fills the buffer, so next() hits the
/// empty-queue fallback (invalidateSelf) and the rebuild hangs until released.
class _EmptyBuffer extends FetchRandomImage {
  int builds = 0;
  final secondBuild = Completer<void>();

  @override
  Future<String> build() async {
    if (++builds > 1) await secondBuild.future;
    return 'image-$builds';
  }
}

void emptyBufferTest() {
  testWidgets('empty buffer: one tap shows the spinner during refetch', (
    tester,
  ) async {
    final fake = _EmptyBuffer();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [fetchRandomImageProvider.overrideWith(() => fake)],
        child: const MaterialApp(
          home: Scaffold(body: NextImageButton(message: 'next')),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);

    await tester.tap(find.byType(IconButton));
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    fake.secondBuild.complete();
    await tester.pump();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
